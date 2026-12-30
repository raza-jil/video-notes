"""Video -> Notes (English + Urdu) API.

Run:  uvicorn app:app --host 0.0.0.0 --port 8000
"""
import json
import re
import shutil
import threading
import time
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Optional

from fastapi import Depends, FastAPI, Header, HTTPException, Query, Request
from pydantic import BaseModel, Field
from fastapi.middleware.cors import CORSMiddleware
from fastapi.concurrency import run_in_threadpool

import config
import downloader
import llm_notes
import notes as notes_lib
from pipeline import PipelineError, extract_audio, probe_duration, transcriber, translator

app = FastAPI(title="Video to Notes API")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

config.JOBS_DIR.mkdir(parents=True, exist_ok=True)
executor = ThreadPoolExecutor(max_workers=1)  # one heavy job at a time
_lock = threading.Lock()
_jobs: dict = {}


@app.on_event("startup")
def _banner():
    import socket
    ips = set()
    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            ips.add(info[4][0])
    except OSError:
        pass
    print("\n  Server is READY.   [code version: wav-fix-2]", flush=True)
    for pkg in ("av", "faster_whisper", "ctranslate2"):
        try:
            mod = __import__(pkg)
            print(f"  {pkg} version: {getattr(mod, '__version__', 'unknown')}", flush=True)
        except Exception as e:
            print(f"  {pkg}: NOT WORKING ({e})", flush=True)
    for ip in sorted(ips):
        if not ip.startswith("127."):
            print(f"  Wi-Fi address for the phone:  http://{ip}:8000", flush=True)
    print("  USB phone: handled automatically (adb reverse).\n", flush=True)


# ------------------------------------------------------------ job storage
def _job_dir(job_id: str) -> Path:
    return config.JOBS_DIR / job_id


def _save(job: dict) -> None:
    if not _job_dir(job["id"]).exists():  # job was deleted/cancelled
        return
    (_job_dir(job["id"]) / "job.json").write_text(json.dumps(job, ensure_ascii=False), encoding="utf-8")


def _get(job_id: str) -> dict:
    if not re.fullmatch(r"[0-9a-f]{32}", job_id):
        raise HTTPException(404, "Job not found")
    with _lock:
        job = _jobs.get(job_id)
    if job is None:
        f = _job_dir(job_id) / "job.json"
        if not f.exists():
            raise HTTPException(404, "Job not found (it may have expired)")
        job = json.loads(f.read_text(encoding="utf-8"))
        with _lock:
            _jobs[job_id] = job
    return job


def _update(job: dict, **kw) -> None:
    with _lock:
        job.update(kw)
        _save(job)


def _cleanup_old_jobs() -> None:
    cutoff = time.time() - config.JOB_TTL_HOURS * 3600
    for d in config.JOBS_DIR.iterdir():
        if d.is_dir() and d.stat().st_mtime < cutoff:
            shutil.rmtree(d, ignore_errors=True)
            with _lock:
                _jobs.pop(d.name, None)


# ------------------------------------------------------------------- auth
def current_user(authorization: Optional[str] = Header(None)) -> str:
    if not config.REQUIRE_AUTH:
        return "anonymous"
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(401, "Please log in again.")
    token = authorization.split(" ", 1)[1].strip()
    try:
        from google.auth.transport import requests as grequests
        from google.oauth2 import id_token
        claims = id_token.verify_firebase_token(token, grequests.Request(), audience=config.FIREBASE_PROJECT_ID)
    except Exception:
        claims = None
    if not claims:
        raise HTTPException(401, "Invalid or expired login. Please log in again.")
    return claims.get("user_id") or claims.get("sub")


def _check_owner(job: dict, user: str) -> None:
    if config.REQUIRE_AUTH and job.get("user") != user:
        raise HTTPException(404, "Job not found")


# -------------------------------------------------------------- endpoints
@app.get("/health")
def health():
    return {
        "ok": True,
        "whisper_model": config.WHISPER_MODEL,
        "max_upload_mb": config.MAX_UPLOAD_MB,
        "claude_notes": llm_notes.enabled(),
        "auth_required": config.REQUIRE_AUTH,
        "code_version": "wav-fix-2",
    }


@app.post("/api/jobs", status_code=201)
async def create_job(
    request: Request,
    filename: str = Query("video.mp4", max_length=200),
    source_lang: str = Query("auto", pattern="^(auto|en|ur)$"),
    outputs: str = Query("both", pattern="^(both|en|ur)$"),
    detail: str = Query("detailed", pattern="^(summary|detailed)$"),
    user: str = Depends(current_user),
):
    """Body = the raw video bytes (streamed straight to disk, up to MAX_UPLOAD_MB)."""
    declared = request.headers.get("content-length")
    if declared and declared.isdigit() and int(declared) > config.MAX_UPLOAD_BYTES:
        raise HTTPException(413, f"File is larger than {config.MAX_UPLOAD_MB} MB.")

    await run_in_threadpool(_cleanup_old_jobs)
    job_id = uuid.uuid4().hex
    jdir = _job_dir(job_id)
    jdir.mkdir(parents=True)
    ext = re.sub(r"[^a-z0-9]", "", Path(filename).suffix.lower())[:8] or "mp4"
    src = jdir / f"source.{ext}"

    size = 0
    try:
        with open(src, "wb") as f:
            async for chunk in request.stream():
                size += len(chunk)
                if size > config.MAX_UPLOAD_BYTES:
                    raise HTTPException(413, f"File is larger than {config.MAX_UPLOAD_MB} MB.")
                await run_in_threadpool(f.write, chunk)
        if size == 0:
            raise HTTPException(400, "Empty upload.")
    except BaseException:
        shutil.rmtree(jdir, ignore_errors=True)
        raise

    job = {
        "id": job_id, "user": user, "status": "queued", "stage": "queued", "progress": 0,
        "message": "Waiting in queue…", "filename": filename, "source": src.name,
        "source_lang": source_lang, "outputs": outputs, "detail": detail, "url": None,
        "error": None, "result": None,
    }
    with _lock:
        _jobs[job_id] = job
    _save(job)
    executor.submit(_process, job_id)
    return {"job_id": job_id}


class UrlJob(BaseModel):
    url: str = Field(max_length=2000)
    source_lang: str = Field("auto", pattern="^(auto|en|ur)$")
    outputs: str = Field("both", pattern="^(both|en|ur)$")
    detail: str = Field("detailed", pattern="^(summary|detailed)$")


@app.post("/api/jobs/url", status_code=201)
async def create_url_job(body: UrlJob, user: str = Depends(current_user)):
    """Create a job from a pasted video link; the server downloads it in the background."""
    url = body.url.strip()
    if not url.lower().startswith(("http://", "https://")):
        raise HTTPException(400, "Please paste a valid link that starts with http:// or https://")
    await run_in_threadpool(_cleanup_old_jobs)
    job_id = uuid.uuid4().hex
    _job_dir(job_id).mkdir(parents=True)
    job = {
        "id": job_id, "user": user, "status": "queued", "stage": "queued", "progress": 0,
        "message": "Waiting in queue…", "filename": url, "source": None,
        "source_lang": body.source_lang, "outputs": body.outputs, "detail": body.detail,
        "url": url, "error": None, "result": None,
    }
    with _lock:
        _jobs[job_id] = job
    _save(job)
    executor.submit(_process, job_id)
    return {"job_id": job_id}


@app.get("/api/jobs/{job_id}")
def job_status(job_id: str, user: str = Depends(current_user)):
    job = _get(job_id)
    _check_owner(job, user)
    return {k: job[k] for k in ("status", "stage", "progress", "message", "error", "result")} | {"job_id": job_id}


@app.delete("/api/jobs/{job_id}")
def delete_job(job_id: str, user: str = Depends(current_user)):
    job = _get(job_id)
    _check_owner(job, user)
    _update(job, status="cancelled")
    shutil.rmtree(_job_dir(job_id), ignore_errors=True)
    with _lock:
        _jobs.pop(job_id, None)
    return {"ok": True}


# ---------------------------------------------------------------- worker
def _process(job_id: str) -> None:
    job = _get(job_id)
    jdir = _job_dir(job_id)
    wav = jdir / "audio.wav"
    src = jdir / job["source"] if job.get("source") else None

    def step(stage, progress, message):
        if job.get("status") == "cancelled":
            raise PipelineError("Cancelled")
        _update(job, status="processing", stage=stage, progress=int(progress), message=message)

    try:
        if job.get("url"):  # ---- link: download first (progress 1-10)
            step("download", 1, "Downloading the video from your link…")
            last_dl = [0.0]

            def on_download(frac):
                if frac - last_dl[0] >= 0.02:
                    last_dl[0] = frac
                    step("download", 1 + 9 * frac, f"Downloading the video… {int(frac * 100)}%")

            src, link_title = downloader.fetch(job["url"], jdir, on_download)
            _update(job, source=src.name, filename=link_title)

        step("audio", 10, "Extracting audio from the video…")
        duration = probe_duration(src)
        extract_audio(src, wav)
        src.unlink(missing_ok=True)  # free the (up to 500 MB) video as early as possible

        step("transcribe", 14, "Converting speech to text… (the first run downloads the model)")
        last = [0.0]

        def on_speech(frac):
            if frac - last[0] >= 0.01:
                last[0] = frac
                step("transcribe", 14 + 58 * frac, f"Converting speech to text… {int(frac * 100)}%")

        lang, segments = transcriber.run(wav, job["source_lang"], duration, on_speech)
        wav.unlink(missing_ok=True)

        step("notes", 74, "Organizing key ideas and timestamps…")
        if job.get("url"):
            title = job["filename"].strip()[:120] or "Video notes"
        else:
            title = re.sub(r"[_\-]+", " ", Path(job["filename"]).stem).strip() or "Video notes"
        wanted_en = job["outputs"] in ("both", "en")
        wanted_ur = job["outputs"] in ("both", "ur")
        doc_en, doc_ur = _make_notes(job, segments, lang, title, duration, wanted_en, wanted_ur, step)

        result = {
            "language": lang,
            "duration": duration,
            "transcript": notes_lib.transcript_text(segments),
            "notes_en": doc_en,
            "notes_ur": doc_ur,
            "detail": job["detail"],
            "title": title,
        }
        _update(job, status="done", stage="done", progress=100, message="Done", result=result)
    except PipelineError as e:
        _update(job, status="error", error=str(e), message=str(e))
    except Exception as e:  # unexpected: keep a readable message for the app
        import traceback
        traceback.print_exc()  # full details in the black server window
        _update(job, status="error", error=f"Processing failed: {e}", message=f"Processing failed: {e}")
    finally:
        for p in (src, wav):
            if p:
                p.unlink(missing_ok=True)


def _make_notes(job, segments, lang, title, duration, want_en, want_ur, step):
    """Returns (notes_en or None, notes_ur or None)."""
    sentences = notes_lib.build_sentences(segments)

    # ---- Optional Claude path (better notes, better Urdu) ----
    if llm_notes.enabled():
        try:
            primary = "en" if want_en else "ur"
            names = {"en": "English", "ur": "Urdu"}
            doc = llm_notes.make_notes(sentences, title, names[primary])
            docs = {primary: doc}
            if want_en and want_ur:
                step("translate", 84, "Translating notes to Urdu…")
                docs["ur"] = llm_notes.translate_notes(doc, "Urdu")
            return docs.get("en"), docs.get("ur")
        except Exception:
            pass  # fall back to the local method below

    # ---- Local method: extractive notes + NLLB translation ----
    base = notes_lib.build_notes(segments, lang, title, duration, job.get("detail", "detailed"))
    docs = {lang: base}
    other = "ur" if lang == "en" else "en"
    if (other == "ur" and want_ur) or (other == "en" and want_en):
        step("translate", 82, f"Translating notes to {'Urdu' if other == 'ur' else 'English'}… (the first run downloads the model)")
        docs[other] = notes_lib.translate_doc(base, translator, lang, other)
    return (docs.get("en") if want_en else None), (docs.get("ur") if want_ur else None)

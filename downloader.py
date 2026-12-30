"""Fetch the media behind a pasted link.

1. Direct file links (.mp4, .mov, .webm, ...) are streamed straight to disk.
2. Web-page links (video sites) are handled by yt-dlp, which downloads only the
   AUDIO track (much smaller and faster, and all we need for notes).

Only use links to videos you have the right to use. Some sites forbid downloading
in their terms of service; that is your responsibility, not the app's.
"""
import ipaddress
import socket
from pathlib import Path
from urllib.parse import urlparse

import requests

import config
from pipeline import PipelineError

UA = "Mozilla/5.0 (VideoToNotes)"
MEDIA_EXT = {".mp4", ".m4v", ".mov", ".mkv", ".webm", ".avi", ".flv", ".wmv", ".3gp",
             ".mpeg", ".mpg", ".ts", ".mp3", ".m4a", ".wav", ".aac", ".ogg", ".opus", ".flac"}
NOT_MEDIA = ("text/html", "application/xhtml+xml", "application/json", "text/plain")


def check_url(url: str) -> None:
    p = urlparse(url)
    if p.scheme not in ("http", "https") or not p.hostname:
        raise PipelineError("Please paste a valid link that starts with http:// or https://")
    if config.ALLOW_PRIVATE_URLS:
        return
    try:
        infos = socket.getaddrinfo(p.hostname, None)
    except OSError:
        raise PipelineError("This website could not be found. Please check the link.")
    for info in infos:
        ip = ipaddress.ip_address(info[4][0])
        if ip.is_private or ip.is_loopback or ip.is_link_local or ip.is_reserved:
            raise PipelineError("This link points to a private network address and cannot be used.")


def _ext_from(url: str, ctype: str) -> str:
    ext = Path(urlparse(url).path).suffix.lower()
    if ext in MEDIA_EXT:
        return ext
    if "/" in ctype:
        sub = ctype.split("/")[1].split("+")[0]
        if sub in ("mp4", "webm", "quicktime", "x-matroska", "mpeg", "ogg", "wav", "aac"):
            return {"quicktime": ".mov", "x-matroska": ".mkv"}.get(sub, "." + sub)
    return ".mp4"


def _download_direct(url, dest_dir: Path, on_progress):
    """Returns (path, title) or None when the link is a web page, not a media file."""
    max_bytes = config.MAX_UPLOAD_BYTES
    try:
        with requests.get(url, stream=True, timeout=(15, 60), headers={"User-Agent": UA}) as r:
            if r.status_code >= 400:
                return None  # not a plain file (many sites refuse bots); caller tries another method
            check_url(r.url)  # after redirects
            ctype = r.headers.get("content-type", "").split(";")[0].strip().lower()
            if ctype in NOT_MEDIA:
                return None
            total = int(r.headers.get("content-length") or 0)
            if total > max_bytes:
                raise PipelineError(f"This video is larger than {config.MAX_UPLOAD_MB} MB.")
            path = dest_dir / ("source" + _ext_from(r.url, ctype))
            done = 0
            with open(path, "wb") as f:
                for chunk in r.iter_content(1024 * 1024):
                    done += len(chunk)
                    if done > max_bytes:
                        raise PipelineError(f"This video is larger than {config.MAX_UPLOAD_MB} MB.")
                    f.write(chunk)
                    if total:
                        on_progress(done / total)
            if done == 0:
                raise PipelineError("The link did not contain any data.")
            title = Path(urlparse(r.url).path).stem or urlparse(r.url).hostname or "Video"
            return path, title
    except requests.RequestException as e:
        raise PipelineError(f"Could not download the link: {e.__class__.__name__}. Check the address and your server's internet.")


def _download_with_ytdlp(url, dest_dir: Path, on_progress):
    try:
        import yt_dlp
    except ImportError:
        raise PipelineError(
            "This link is a web page. Install yt-dlp on the server (pip install yt-dlp) "
            "or paste a direct video file link (for example ending in .mp4)."
        )

    def hook(d):
        if d.get("status") == "downloading":
            total = d.get("total_bytes") or d.get("total_bytes_estimate") or 0
            if total:
                on_progress(min(1.0, d.get("downloaded_bytes", 0) / total))

    opts = {
        "format": "bestaudio/best",
        "outtmpl": str(dest_dir / "source.%(ext)s"),
        "noplaylist": True,
        "max_filesize": config.MAX_UPLOAD_BYTES,
        "quiet": True,
        "no_warnings": True,
        "progress_hooks": [hook],
        "socket_timeout": 30,
    }
    if config.YTDLP_COOKIES:
        opts["cookiefile"] = config.YTDLP_COOKIES
    elif config.YTDLP_BROWSER:
        opts["cookiesfrombrowser"] = (config.YTDLP_BROWSER,)
    def _run(o):
        with yt_dlp.YoutubeDL(o) as ydl:
            return ydl.extract_info(url, download=True)

    try:
        try:
            info = _run(opts)
        except Exception as first:
            if "cookiesfrombrowser" in opts and "cookie" in str(first).lower():
                print("[yt-dlp] browser login could not be read; trying without it", flush=True)
                opts.pop("cookiesfrombrowser")
                info = _run(opts)
            else:
                raise
    except Exception as e:
        msg = str(e).replace("ERROR: ", "").strip()
        low = msg.lower()
        print(f"[yt-dlp] real error from the website: {msg}", flush=True)  # visible in the server window
        if any(k in low for k in ("429", "too many requests", "sign in", "not a bot", "confirm you")):
            raise PipelineError(
                "This website is blocking automatic downloads right now (it asked for a sign-in or "
                "returned error 429). Save the video to your phone and use the Upload option, "
                "or paste a direct video file link (for example ending in .mp4).")
        if "private" in low or "unavailable" in low or "removed" in low:
            raise PipelineError("This video is private, removed or not available in your region.")
        raise PipelineError(f"Could not download this link. ({msg[:160]})")

    files = [p for p in dest_dir.glob("source.*") if p.suffix not in (".part", ".ytdl")]
    if not files:
        raise PipelineError("The link was found but no media could be downloaded from it.")
    return files[0], (info or {}).get("title") or "Video"


def fetch(url: str, dest_dir: Path, on_progress):
    """Returns (path_to_media_file, title). Raises PipelineError with a friendly message."""
    check_url(url)
    ext = Path(urlparse(url).path).suffix.lower()

    if ext in MEDIA_EXT:  # looks like a plain file link: download directly first
        direct = _download_direct(url, dest_dir, on_progress)
        if direct:
            return direct
        return _download_with_ytdlp(url, dest_dir, on_progress)

    # Web page link (YouTube, TikTok, Facebook, ...): yt-dlp first, plain download as backup.
    try:
        return _download_with_ytdlp(url, dest_dir, on_progress)
    except PipelineError as first_error:
        try:
            direct = _download_direct(url, dest_dir, on_progress)
        except PipelineError:
            direct = None
        if direct:
            return direct
        raise first_error

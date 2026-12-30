# Video → Notes backend (English + Urdu)

Receives a video (up to 500 MB) from the Flutter app, extracts the audio, converts speech to text
(faster-whisper), writes structured notes, and translates them between English and Urdu (NLLB).

## 1. Install (once)
1. Python 3.10+ and **ffmpeg** (`ffmpeg -version` must work; Windows: `winget install ffmpeg`).
2. ```
   cd backend
   python -m venv venv
   venv\Scripts\activate          # Linux/Mac: source venv/bin/activate
   pip install -r requirements.txt
   ```
   (No PyTorch needed. The first job downloads the Whisper model (~0.5 GB for `small`) and the translation model (~0.7 GB).)

**Windows shortcut:** double-click `start_backend.bat`. It creates the environment, keeps all big downloads
on **D:** (edit `DRIVE=D:` inside if needed) and starts the server.

## 2. Run
```
uvicorn app:app --host 0.0.0.0 --port 8000
```
Check http://localhost:8000/health in a browser.

## 3. Settings (environment variables)
| Variable | Default | Meaning |
|---|---|---|
| `WHISPER_MODEL` | `small` | `tiny/base/small/medium/large-v3`. **Use `medium` or `large-v3` for good Urdu** (GPU strongly advised). |
| `WHISPER_DEVICE` | `auto` | `cpu` or `cuda` |
| `MAX_UPLOAD_MB` | `500` | Upload limit |
| `ANTHROPIC_API_KEY` | empty | If set, notes + Urdu are written by Claude (better quality). Empty = fully local & free. |
| `REQUIRE_AUTH` | `0` | Set to `1` to accept only logged-in Firebase users (**do this on any public server**). |
| `JOB_TTL_HOURS` | `24` | Videos/results are deleted from the server after this time |

Example (Windows): `set WHISPER_MODEL=medium` then run uvicorn.

## API
- `POST /api/jobs?filename=x.mp4&source_lang=auto|en|ur&outputs=both|en|ur&detail=summary|detailed` – body = raw video bytes → `{job_id}`
- `POST /api/jobs/url` – JSON `{url, source_lang, outputs, detail}`; the server downloads the link itself → `{job_id}`
- `GET /api/jobs/{id}` → `{status: queued|processing|done|error, progress, message, result}`
- `DELETE /api/jobs/{id}`

## Video links
* Direct file links (`.mp4`, `.mov`, `.webm`, `.mkv`, audio files…) are downloaded straight away.
* Web-page links (video sites) use **yt-dlp** (installed by requirements) and download only the audio.
  Use links to videos you have the right to use; some sites forbid downloading in their terms.
* Links to private/LAN addresses are blocked unless `ALLOW_PRIVATE_URLS=1`.
* Maximum size is the same 500 MB.

### If a video link says "blocking automatic downloads" (error 429 / sign in)
1. The server window prints `[yt-dlp] real error from the website: ...` - that is the real reason.
2. Keep yt-dlp fresh (start_backend.bat does it) and, for YouTube, install a JavaScript runtime: `winget install DenoLand.Deno`, then restart.
3. Log in to the site in **Firefox** on this PC and set `YTDLP_BROWSER=firefox` in start_backend.bat (or `YTDLP_COOKIES=path\to\cookies.txt`).
4. Always works: save the video to the phone and use **Upload**, or use a direct `.mp4` link.

"""All settings come from environment variables so nothing is hard-coded."""
import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = Path(os.getenv("DATA_DIR", BASE_DIR / "data"))
JOBS_DIR = DATA_DIR / "jobs"

# Upload limit (the app enforces the same 500 MB limit before uploading).
MAX_UPLOAD_MB = int(os.getenv("MAX_UPLOAD_MB", "500"))
MAX_UPLOAD_BYTES = MAX_UPLOAD_MB * 1024 * 1024

# ---- Speech-to-text (faster-whisper) ----
# tiny | base | small | medium | large-v3   (bigger = more accurate, slower)
# Urdu needs at least "medium" for good results; "large-v3" is best (GPU advised).
WHISPER_MODEL = os.getenv("WHISPER_MODEL", "small")
WHISPER_DEVICE = os.getenv("WHISPER_DEVICE", "auto")        # auto | cpu | cuda
WHISPER_COMPUTE = os.getenv("WHISPER_COMPUTE", "auto")      # auto | int8 | float16

# ---- English <-> Urdu translation (Meta NLLB, runs locally) ----
# Runs with CTranslate2 (no PyTorch needed -> about 1 GB instead of 5 GB on disk).
NLLB_CT2_MODEL = os.getenv("NLLB_CT2_MODEL", "JustFrederik/nllb-200-distilled-600M-ct2-int8")
NLLB_TOKENIZER = os.getenv("NLLB_TOKENIZER", "facebook/nllb-200-distilled-600M")

# ---- Optional: better notes + Urdu with Claude (leave empty to stay 100% local) ----
ANTHROPIC_API_KEY = os.getenv("ANTHROPIC_API_KEY", "")
ANTHROPIC_MODEL = os.getenv("ANTHROPIC_MODEL", "claude-sonnet-5-5")
LLM_MAX_TRANSCRIPT_CHARS = int(os.getenv("LLM_MAX_TRANSCRIPT_CHARS", "200000"))

# ---- Security ----
# Set REQUIRE_AUTH=1 to accept only requests carrying a valid Firebase login token.
REQUIRE_AUTH = os.getenv("REQUIRE_AUTH", "0") == "1"
FIREBASE_PROJECT_ID = os.getenv("FIREBASE_PROJECT_ID", "video-to-text-converter-db923")

# Optional cookies.txt for yt-dlp (helps with sites that ask you to sign in).
YTDLP_COOKIES = os.getenv("YTDLP_COOKIES", "")
# Or let yt-dlp read the login cookies of a browser on this PC: firefox | chrome | edge | brave
YTDLP_BROWSER = os.getenv("YTDLP_BROWSER", "")

# Video links: block private/LAN addresses (protects your network). Set to 1 to allow.
ALLOW_PRIVATE_URLS = os.getenv("ALLOW_PRIVATE_URLS", "0") == "1"

# Finished jobs are deleted from the server after this many hours.
JOB_TTL_HOURS = int(os.getenv("JOB_TTL_HOURS", "24"))

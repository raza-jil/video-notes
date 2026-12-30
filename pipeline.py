"""Heavy lifting: ffmpeg audio extraction, speech-to-text, translation.

Models are loaded lazily on first use (so the server starts instantly) and
then kept in memory for the next jobs.
"""
import subprocess
import threading
from pathlib import Path

import config


class PipelineError(Exception):
    """An error whose message is safe and useful to show to the app user."""


# ------------------------------------------------------------------ ffmpeg
def probe_duration(path: Path) -> float:
    try:
        out = subprocess.run(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration",
             "-of", "default=nw=1:nk=1", str(path)],
            capture_output=True, text=True, timeout=120,
        )
        return float(out.stdout.strip())
    except FileNotFoundError:
        raise PipelineError("ffmpeg/ffprobe is not installed on the server.")
    except Exception:
        return 0.0


def extract_audio(src: Path, dst: Path) -> None:
    """Video -> 16 kHz mono WAV (the format speech models expect)."""
    cmd = ["ffmpeg", "-y", "-nostdin", "-loglevel", "error", "-i", str(src),
           "-vn", "-map", "0:a:0?", "-ac", "1", "-ar", "16000",
           "-c:a", "pcm_s16le", str(dst)]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True)
    except FileNotFoundError:
        raise PipelineError("ffmpeg is not installed on the server.")
    if proc.returncode != 0 and "does not contain any stream" in proc.stderr:
        raise PipelineError("This video has no audio track, so there is nothing to convert.")
    if proc.returncode != 0:
        raise PipelineError("This file could not be read as a video. " + proc.stderr.strip()[-200:])
    if not dst.exists() or dst.stat().st_size < 2000:
        raise PipelineError("This video has no audio track, so there is nothing to convert.")


def load_wav_16k(path: Path):
    """Read the 16 kHz mono WAV made by ffmpeg into a float32 array (no extra audio library needed)."""
    import wave
    import numpy as np
    with wave.open(str(path), "rb") as w:
        if w.getframerate() != 16000 or w.getnchannels() != 1 or w.getsampwidth() != 2:
            raise PipelineError("Unexpected audio format after conversion.")
        data = w.readframes(w.getnframes())
    return np.frombuffer(data, dtype=np.int16).astype(np.float32) / 32768.0


# ----------------------------------------------------------------- Whisper
class Transcriber:
    def __init__(self):
        self._model = None
        self._lock = threading.Lock()

    @property
    def model(self):
        with self._lock:
            if self._model is None:
                from faster_whisper import WhisperModel  # imported lazily (heavy)
                self._model = WhisperModel(
                    config.WHISPER_MODEL,
                    device=config.WHISPER_DEVICE,
                    compute_type=config.WHISPER_COMPUTE,
                )
            return self._model

    def run(self, wav: Path, source_lang: str, duration: float, on_progress):
        """Returns (language, segments).

        language is the language of the returned text: 'en' or 'ur'.
        Videos in any other language are translated to English by Whisper itself.
        segments = [{"start": s, "end": s, "text": str}]
        """
        model = self.model
        audio = load_wav_16k(wav)  # pass the samples directly: avoids the PyAV decoder
        opts = dict(beam_size=5, vad_filter=True, condition_on_previous_text=False)
        task = "transcribe"
        lang = None if source_lang == "auto" else source_lang

        segs, info = model.transcribe(audio, language=lang, task=task, **opts)
        detected = info.language

        # Whisper often labels spoken Urdu as Hindi (and then writes Devanagari).
        # Spoken Hindi/Urdu is the same language, so force Urdu script in auto mode.
        if source_lang == "auto" and detected == "hi":
            detected = "ur"
            segs, info = model.transcribe(audio, language="ur", task=task, **opts)

        out_lang = detected
        if detected not in ("en", "ur"):
            # Any other language: let Whisper translate straight into English.
            out_lang = "en"
            segs, info = model.transcribe(audio, language=detected, task="translate", **opts)

        total = duration or getattr(info, "duration", 0.0) or 1.0
        result = []
        for seg in segs:
            text = seg.text.strip()
            if text:
                result.append({"start": float(seg.start), "end": float(seg.end), "text": text})
            on_progress(min(1.0, float(seg.end) / total))
        if not result:
            raise PipelineError("No speech was detected in this video.")
        return out_lang, result


# -------------------------------------------------------------------- NLLB
NLLB_CODES = {"en": "eng_Latn", "ur": "urd_Arab"}


class Translator:
    """English <-> Urdu with Meta NLLB through CTranslate2 (CPU or GPU, no PyTorch)."""
    BATCH = 8

    def __init__(self):
        self._tok = None
        self._model = None
        self._lock = threading.Lock()

    def _load(self):
        with self._lock:
            if self._model is None:
                import ctranslate2
                from huggingface_hub import snapshot_download
                from transformers import AutoTokenizer
                path = snapshot_download(config.NLLB_CT2_MODEL)
                self._model = ctranslate2.Translator(path, device="auto")
                self._tok = AutoTokenizer.from_pretrained(config.NLLB_TOKENIZER)

    def translate(self, texts, src: str, tgt: str, on_progress=None):
        """Translate a list of strings. Empty strings are passed through."""
        if src == tgt:
            return list(texts)
        self._load()
        self._tok.src_lang = NLLB_CODES[src]
        target = NLLB_CODES[tgt]

        result = [""] * len(texts)
        todo = [i for i, t in enumerate(texts) if t and t.strip()]
        for n in range(0, len(todo), self.BATCH):
            idx = todo[n:n + self.BATCH]
            sources = [self._tok.convert_ids_to_tokens(self._tok.encode(texts[i], truncation=True, max_length=256))
                       for i in idx]
            outs = self._model.translate_batch(
                sources, target_prefix=[[target]] * len(sources),
                beam_size=4, max_decoding_length=256,
            )
            for i, out in zip(idx, outs):
                tokens = out.hypotheses[0][1:]  # drop the language tag
                result[i] = self._tok.decode(self._tok.convert_tokens_to_ids(tokens), skip_special_tokens=True)
            if on_progress:
                on_progress(min(1.0, (n + self.BATCH) / max(1, len(todo))))
        return result


transcriber = Transcriber()
translator = Translator()

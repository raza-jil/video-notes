"""Optional higher-quality notes using the Claude API.

Only used when ANTHROPIC_API_KEY is set. Any failure raises an exception and
the caller silently falls back to the free local method, so a job never fails
because of this module.
"""
import json

import httpx

import config
from notes import fmt_time, normalize_doc

API_URL = "https://api.anthropic.com/v1/messages"

SCHEMA = (
    '{"title": str, "summary": str (one short paragraph), "key_points": [str] (6-10 items), '
    '"sections": [{"title": str, "start": number (seconds), "bullets": [str] (3-6 items)}]}'
)


def enabled() -> bool:
    return bool(config.ANTHROPIC_API_KEY)


def _ask(system: str, user: str, max_tokens: int = 8000) -> dict:
    resp = httpx.post(
        API_URL,
        headers={
            "x-api-key": config.ANTHROPIC_API_KEY,
            "anthropic-version": "2023-06-01",
            "content-type": "application/json",
        },
        json={
            "model": config.ANTHROPIC_MODEL,
            "max_tokens": max_tokens,
            "system": system,
            "messages": [{"role": "user", "content": user}],
        },
        timeout=600,
    )
    resp.raise_for_status()
    text = "".join(b.get("text", "") for b in resp.json().get("content", []))
    start, end = text.find("{"), text.rfind("}")
    if start < 0 or end <= start:
        raise ValueError("Model did not return JSON")
    return json.loads(text[start:end + 1])


def make_notes(sentences, title: str, target: str) -> dict:
    """sentences = [{"start": s, "text": str}] -> notes document in `target` language."""
    body = "\n".join(f"[{fmt_time(s['start'])}|{int(s['start'])}] {s['text']}" for s in sentences)
    if len(body) > config.LLM_MAX_TRANSCRIPT_CHARS:
        raise ValueError("Transcript too long for the LLM path")
    system = (
        "You turn video transcripts into clear, accurate study notes. Use only information "
        "present in the transcript. Reply with a single JSON object and nothing else."
    )
    user = (
        f"Write notes in {target} for the video transcript below. Each line starts with "
        f"[mm:ss|seconds]. Use this exact JSON shape: {SCHEMA}. Group sections by topic, in "
        f"order, and set each section's start to the seconds value where the topic begins.\n\n{body}"
    )
    return normalize_doc(_ask(system, user), title)


def translate_notes(doc: dict, target: str) -> dict:
    system = (
        "You are a precise translator. Translate every text value of the JSON into the target "
        "language, keep the JSON structure and numbers unchanged, and reply with JSON only."
    )
    user = f"Target language: {target}\n\n{json.dumps(doc, ensure_ascii=False)}"
    return normalize_doc(_ask(system, user), doc["title"])

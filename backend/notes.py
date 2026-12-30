"""Turns transcript segments into structured study notes.

Notes document format (same for English and Urdu):
{
  "title": str,
  "summary": str,
  "key_points": [str],
  "sections": [{"title": str, "start": float_seconds, "bullets": [str]}]
}

The local method is extractive: it scores sentences by how many important
words they contain and keeps the best ones in their original order.
"""
import math
import re
from collections import Counter

ENDERS = ".!?؟۔"
SENT_SPLIT = re.compile(r"(?<=[.!?؟۔])\s+")
WORD_RE = re.compile(r"[\w']+", re.UNICODE)

STOP_EN = set(
    """a about above after again all also am an and any are as at be because been before being below
    between both but by can could did do does doing down during each few for from further had has have
    having he her here hers him his how i if in into is it its just like me more most my no nor not now
    of off on once one only or other our out over own really same she should so some such than that the
    their them then there these they this those through to too under until up us very was we were what
    when where which while who whom why will with would you your yeah okay um uh gonna going know get
    got say said want let see thing things way well right""".split()
)

STOP_UR = set(
    """کی کا کے میں ہے ہیں اور سے کو نے پر یہ وہ کہ تو بھی ہو ہی کر تھا تھی تھے تھیں گا گی گے جو اس ان
    ایک کیا لیے لئے ساتھ بہت اپنے اپنی اپنا جب تک لیکن اگر پھر کوئی سب ہم آپ مجھے ہمیں رہا رہی رہے والا
    والی والے کرنا کرتے کرتا کرتی کریں کرنے ہوتا ہوتی ہوتے ہوا ہوئی ہوئے سکتا سکتی سکتے جا جاتا جاتی
    جاتے جائے وغیرہ یہاں وہاں کیونکہ چاہیے چاہئے اسے انہیں جس جن کسی ہوں دیا دی دیں دیتے لے لیں کہا
    کہتے کہتی ہمارے ہماری ہمارا آپ کے میرے میری میرا تم تمہارے ان کے اسی انہی ابھی اب جی جیسے مثلا""".split()
)


# ---------------------------------------------------------------- helpers
def fmt_time(seconds: float) -> str:
    seconds = int(max(0, seconds))
    h, rem = divmod(seconds, 3600)
    m, s = divmod(rem, 60)
    return f"{h}:{m:02d}:{s:02d}" if h else f"{m:02d}:{s:02d}"


def _stop(lang: str):
    return STOP_UR if lang == "ur" else STOP_EN


def _content_words(text: str, lang: str):
    stop = _stop(lang)
    min_len = 2 if lang == "ur" else 3
    words = (w.lower() for w in WORD_RE.findall(text))
    return [w for w in words if len(w) >= min_len and w not in stop and not w.isdigit()]


def build_sentences(segments, max_words=45):
    """Merge Whisper segments until a sentence ends (or gets too long)."""
    sents, buf, start = [], [], None
    for seg in segments:
        text = (seg.get("text") or "").strip()
        if not text:
            continue
        if start is None:
            start = float(seg.get("start", 0.0))
        buf.append(text)
        joined = " ".join(buf)
        if text[-1] in ENDERS or len(joined.split()) >= max_words:
            sents.append({"start": start, "text": joined})
            buf, start = [], None
    if buf:
        sents.append({"start": start or 0.0, "text": " ".join(buf)})
    return sents


def transcript_text(segments) -> str:
    """Readable transcript: one timestamped paragraph per sentence."""
    return "\n".join(f"[{fmt_time(s['start'])}] {s['text']}" for s in build_sentences(segments))


def _score_sentences(sents, lang, freq):
    scores = []
    for s in sents:
        words = _content_words(s["text"], lang)
        n_all = len(s["text"].split())
        if len(words) < 3 or n_all < 5:
            scores.append(0.0)
            continue
        score = sum(freq[w] for w in set(words)) / math.sqrt(len(words))
        if n_all > 50:  # very long run-on sentence: less useful as a note
            score *= 0.7
        scores.append(score)
    return scores


def _top(sents, scores, k, exclude=()):
    ranked = sorted(
        (i for i in range(len(sents)) if i not in exclude and scores[i] > 0),
        key=lambda i: scores[i],
        reverse=True,
    )[:k]
    return sorted(ranked)  # back to chronological order


def _normalise_freq(counter):
    if not counter:
        return counter
    top = max(counter.values())
    return Counter({w: c / top for w, c in counter.items()})


def _split_sections(sents, duration):
    if not sents:
        return []
    window = max(300.0, (duration or sents[-1]["start"]) / 24.0)  # <= ~24 sections
    sections, current, limit = [], [], sents[0]["start"] + window
    for s in sents:
        if s["start"] >= limit and len(current) >= 4:
            sections.append(current)
            current, limit = [], s["start"] + window
        current.append(s)
    if current:
        if sections and len(current) < 3:
            sections[-1].extend(current)  # don't leave a tiny last section
        else:
            sections.append(current)
    return sections


# ---------------------------------------------------------------- main API
def build_notes(segments, lang: str, title: str, duration: float = 0.0, detail: str = "detailed") -> dict:
    short = detail == "summary"
    sents = build_sentences(segments)
    if not sents:
        return {"title": title, "summary": "", "key_points": [], "sections": []}

    freq = _normalise_freq(Counter(w for s in sents for w in _content_words(s["text"], lang)))
    scores = _score_sentences(sents, lang, freq)
    n = len(sents)

    k_sum = min(3 if short else 4, max(1, n // 4))
    summary_idx = _top(sents, scores, k_sum)
    k_key = min(5 if short else 8, max(0, (n - k_sum) // 3))
    key_idx = _top(sents, scores, k_key, exclude=set(summary_idx))

    # Sections (time based) with their own bullets and keywords.
    groups = _split_sections(sents, duration)
    doc_freq = Counter()
    for g in groups:
        doc_freq.update({w for s in g for w in _content_words(s["text"], lang)})

    sections = []
    for g in groups:
        local = Counter(w for s in g for w in _content_words(s["text"], lang))
        keywords = sorted(
            local,
            key=lambda w: local[w] * math.log(1 + len(groups) / doc_freq[w]),
            reverse=True,
        )[:3]
        local_scores = _score_sentences(g, lang, _normalise_freq(local))
        k = min(3, max(1, round(len(g) / 10))) if short else min(6, max(2, round(len(g) / 6)))
        picked = _top(g, local_scores, k) or list(range(min(2, len(g))))
        sections.append(
            {
                "title": (", ".join(keywords)[:1].upper() + ", ".join(keywords)[1:]),
                "start": g[0]["start"],
                "bullets": [g[i]["text"] for i in picked],
            }
        )

    return {
        "title": title,
        "summary": " ".join(sents[i]["text"] for i in summary_idx),
        "key_points": [sents[i]["text"] for i in key_idx],
        "sections": sections,
    }


def normalize_doc(d: dict, title: str) -> dict:
    """Make sure a document (e.g. produced by an LLM) has exactly the expected shape."""
    sections = []
    for s in d.get("sections") or []:
        try:
            start = float(s.get("start", s.get("start_seconds", 0)) or 0)
        except (TypeError, ValueError):
            start = 0.0
        sections.append(
            {
                "title": str(s.get("title", "")),
                "start": start,
                "bullets": [str(b) for b in (s.get("bullets") or [])],
            }
        )
    return {
        "title": str(d.get("title") or title),
        "summary": str(d.get("summary", "")),
        "key_points": [str(k) for k in (d.get("key_points") or [])],
        "sections": sections,
    }


def translate_doc(doc: dict, translator, src: str, tgt: str) -> dict:
    """Translate every text field of a notes document with the NLLB translator."""
    summary_sents = [p for p in SENT_SPLIT.split(doc["summary"]) if p.strip()]
    flat = list(summary_sents)
    flat += doc["key_points"]
    for s in doc["sections"]:
        flat.append(s["title"])
        flat += s["bullets"]

    out = iter(translator.translate(flat, src, tgt))
    summary = " ".join(next(out) for _ in summary_sents)
    key_points = [next(out) for _ in doc["key_points"]]
    sections = []
    for s in doc["sections"]:
        title = next(out)
        sections.append({"title": title, "start": s["start"], "bullets": [next(out) for _ in s["bullets"]]})
    return {"title": doc["title"], "summary": summary, "key_points": key_points, "sections": sections}

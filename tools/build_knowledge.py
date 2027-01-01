"""Rebuild the optional local search index after editing the science notes."""
import hashlib
import json
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1] / "assets" / "nasa"
MODEL = "all-minilm"


def main():
    # Universal newlines keep the fingerprint stable across Windows checkouts.
    raw = (ROOT / "knowledge.json").read_text(encoding="utf-8")
    notes = json.loads(raw)
    texts = [f"{n['title']}. {n['text']}" for n in notes]
    data = json.dumps(dict(model=MODEL, input=texts, keep_alive=0)).encode()
    req = Request("http://127.0.0.1:11434/api/embed", data,
                  headers={"Content-Type": "application/json"})
    with urlopen(req, timeout=120) as response:
        vectors = json.load(response)["embeddings"]
    if len(vectors) != len(notes) or any(len(v) != 384 for v in vectors):
        raise ValueError("Unexpected embedding count or dimension")
    rows = {n["id"]: [round(x * 10000) for x in v] for n, v in zip(notes, vectors)}
    if len(rows) != len(notes):
        raise ValueError("Duplicate note IDs")
    out = dict(model=MODEL, digest=hashlib.sha256(raw.encode()).hexdigest(), rows=rows)
    (ROOT / "knowledge_vectors.json").write_text(json.dumps(out, separators=(",", ":")) + "\n",
                                                 encoding="utf-8")
    print(f"Indexed {len(rows)} notes with {MODEL}")


if __name__ == "__main__":
    main()

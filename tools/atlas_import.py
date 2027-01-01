"""Refresh a local AETHER research library. Python 3.10+, standard library only."""

import argparse
import base64
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timezone
from hashlib import sha256
from html.parser import HTMLParser
from http.client import HTTPException
from xml.etree.ElementTree import ParseError
import json
import math
import os
from pathlib import Path
import re
import sqlite3
import ssl
import subprocess
from email.parser import BytesParser
from urllib.parse import urljoin
import struct
import tempfile
import threading
import time
from urllib.error import HTTPError
from urllib.request import Request, HTTPRedirectHandler, build_opener, ProxyHandler

from atlas_sources import HOST, SEEDS, discover, path_of

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/nasa/atlas_library.dat"
CACHE = ROOT / "build/atlas"
MODEL = "all-minilm"
LIMIT = 2400
PAGE_LIMIT = 40
LOCK = threading.Lock()
next_request = 0.0


def digest(s):
    return sha256(s.encode("utf8")).hexdigest()


def now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


class Redirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if not path_of(newurl):
            raise ValueError("Off-site redirect blocked")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args):
        raise ValueError("Local endpoint cannot redirect")


class CertificateFailure(RuntimeError):
    """Stop this refresh, including its fallback URL queue."""


WINDOWS_CURL = (
    Path(os.environ.get("SystemRoot", r"C:\Windows")) / "System32" / "curl.exe"
    if os.name == "nt"
    else None
)
use_native = False
cert_blocked = threading.Event()


def native_download(url, headers):
    # Use the OS HTTP client only after Python rejects the TLS chain.
    # Keep certificate validation on and check every redirect ourselves.
    with tempfile.TemporaryDirectory() as tmp:
        head = Path(tmp) / "headers"
        body = Path(tmp) / "body"
        for _ in range(5):
            command = [
                str(WINDOWS_CURL),
                "--disable",
                "--silent",
                "--show-error",
                "--proto",
                "=https",
                "--max-time",
                "20",
                "--max-filesize",
                "4000000",
                "--dump-header",
                str(head),
                "--output",
                str(body),
                "--write-out",
                "%{http_code}",
            ]
            for k, v in headers.items():
                if k in ("User-Agent", "If-Modified-Since", "If-None-Match") and not any(
                    c in v for c in "\r\n\0"
                ):
                    command.extend(["--header", f"{k}: {v}"])
            result = subprocess.run(command + ["--url", url], capture_output=True)
            if result.returncode in (35, 51, 60, 77, 83, 90, 91):
                raise CertificateFailure(result.stderr.decode(errors="replace")[:240])
            if result.returncode:
                raise OSError(result.stderr.decode(errors="replace")[:240])
            status = int(result.stdout)
            block = head.read_bytes().replace(b"\r\n", b"\n").strip().split(b"\n\n")[-1]
            fields = BytesParser().parsebytes(block.partition(b"\n")[2])
            if status == 304:
                return None, url, fields
            if status in (301, 302, 303, 307, 308):
                dest = urljoin(url, fields.get("Location", ""))
                if not path_of(dest) or dest == url:
                    raise ValueError("Invalid NASA redirect")
                url = dest
                continue
            if status != 200:
                raise HTTPError(url, status, "NASA Science", fields, None)
            if body.stat().st_size > 4_000_000:
                raise ValueError("Oversized response")
            return body.read_bytes(), url, fields
    raise ValueError("Too many NASA redirects")


def verified_download(url, headers):
    global use_native
    if not use_native:
        try:
            with build_opener(Redirect()).open(Request(url, headers=headers), timeout=20) as r:
                body = r.read(4_000_001)
                if len(body) > 4_000_000:
                    raise ValueError("Oversized response")
                return body, r.url, r.headers
        except OSError as err:
            reason = getattr(err, "reason", err)
            if not isinstance(reason, ssl.SSLCertVerificationError):
                raise
            if WINDOWS_CURL is None or not WINDOWS_CURL.is_file():
                raise CertificateFailure(str(reason)) from err
            use_native = True
            print(
                "Python could not verify NASA's certificate. Retrying with Windows curl and full TLS checks.",
                flush=True,
            )
    return native_download(url, headers)


def download(url, headers=None):
    global next_request
    if not (
        path_of(url)
        or re.fullmatch(re.escape(HOST) + r"wp-sitemap(-posts-(topic|mission)-[0-9]+)?\.xml", url)
    ):
        raise ValueError("Unexpected source")
    headers = dict(headers or {})
    headers["User-Agent"] = "AETHER-Observatory/2.3 (educational science reader)"
    with LOCK:
        if cert_blocked.is_set():
            raise CertificateFailure("Stopped after a certificate failure. Existing library kept.")
        time.sleep(max(0, next_request - time.monotonic()))
        next_request = time.monotonic() + 1
    try:
        return verified_download(url, headers)
    except CertificateFailure as err:
        cert_blocked.set()
        raise CertificateFailure(
            f"NASA verification failed. {err}\nComputer UTC {now()}. Check Settings > Time & language > Date & time, "
            "sync the clock, then retry on a trusted network. Existing library kept. "
            "If the certificate really expired, wait for renewal."
        ) from err
    except HTTPError as err:
        if err.code == 304:
            return None, url, err.headers
        if err.code in (429, 503):
            with LOCK:
                try:
                    delay = float(err.headers.get("Retry-After", 30))
                except ValueError:
                    delay = 60
                next_request = max(next_request, time.monotonic() + max(30, min(delay, 300)))
        raise


class Article(HTMLParser):
    """Only read NASA's main editorial text and headings. Ignore cards and media."""

    def __init__(self):
        super().__init__()
        self.dates = {"published": "", "modified": ""}
        self.section = self.title = self.active = ""
        self.main = False
        self.skip = 0
        self.parts = []
        self.blocks = []

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        prop = attrs.get("property", "")
        if prop in ("article:published_time", "article:modified_time"):
            key = "published" if "published" in prop else "modified"
            self.dates[key] = (attrs.get("content") or "")[:10]
        if tag == "main":
            self.main = True
        if tag in ("aside", "figure", "script", "style", "nav", "footer", "noscript", "template"):
            self.skip += 1
        if not self.main or self.skip:
            return
        cls = (attrs.get("class") or "").split()
        if tag in ("h1", "h2", "h3", "p"):
            self.active = ""
            if (
                tag == "h1"
                or "wp-block-heading" in cls
                or tag == "p"
                and (
                    "wp-block-paragraph" in cls
                    or "hds-listicle-list-description" in cls
                    or "p-lg" in cls
                    and ("margin-top-0" in cls or "color-carbon-30-important" in cls)
                )
            ):
                self.parts = []
                self.active = tag

    def handle_data(self, data):
        if self.active and not self.skip:
            self.parts.append(data)

    def handle_endtag(self, tag):
        if tag == "main":
            self.main = False
        if tag in ("aside", "figure", "script", "style", "nav", "footer", "noscript", "template"):
            self.skip = max(0, self.skip - 1)
        if tag != self.active or self.skip:
            return
        text = " ".join("".join(self.parts).split())
        self.active = ""
        if tag == "h1" and not self.title:
            self.title = text[:85]
        elif tag in ("h2", "h3"):
            self.section = text[:80]
        elif tag == "p" and len(text) >= 75:
            self.blocks.append((self.section, text))


def split_text(text):
    # Keep whole sentences together within MiniLM's short input window.
    current = ""
    for sentence in re.split(r"(?<=[.!?])\s+(?=[A-Z0-9“])", text):
        if len(current) + len(sentence) > 610 and current:
            yield current
            current = ""
        if len(sentence) <= 750:
            current = (current + " " + sentence).strip()
    if current:
        yield current


def extract(raw, path):
    article = Article()
    article.feed(raw.decode("utf-8"))
    article.close()
    if not article.title:
        raise ValueError("Missing article heading")
    seen = set()
    chunks = []
    for section, paragraph in article.blocks:
        if re.search(
            r"©|copyright|all rights reserved|https?://|click here|^read more|^learn more|^download |^credits?:|^image credit|^this (image|video|animation|illustration)",
            paragraph,
            re.I,
        ):
            continue
        for text in split_text(paragraph):
            if len(text) < 75 or len(text.split()) < 13:
                continue
            key = digest(" ".join(re.findall(r"[a-z0-9]+", text.lower())))
            if key in seen:
                continue
            seen.add(key)
            title = article.title
            if section and section.lower() != title.lower():
                title += " · " + section
            chunks.append(dict(id="n" + key[:20], title=title, text=text))
    if not chunks:
        raise ValueError("No eligible article text")
    return dict(article.dates, title=article.title, path=path), chunks[:PAGE_LIMIT]


def connect(path):
    db = sqlite3.connect(path, timeout=15)
    db.executescript("""
    CREATE TABLE IF NOT EXISTS pages(
        source TEXT PRIMARY KEY, checked TEXT, etag TEXT, modified TEXT,
        fingerprint TEXT, meta TEXT, passages TEXT);
    CREATE TABLE IF NOT EXISTS embeddings(
        key TEXT PRIMARY KEY, vector BLOB);
    """)
    return db


def update(db, path, fetch, age):
    # All DB work happens on the caller's thread, downloads can be concurrent.
    args = plan(db, path, age)
    if args is None:
        return "cached"
    return store(db, path, fetch(HOST + path, args))


def plan(db, path, age):
    row = db.execute("SELECT checked,etag,modified FROM pages WHERE source=?", (path,)).fetchone()
    if not row:
        return {}
    seconds = time.time() - datetime.fromisoformat(row[0]).timestamp()
    if 0 <= seconds < age * 86400:
        return None
    return {k: v for k, v in zip(("If-None-Match", "If-Modified-Since"), row[1:]) if v}


def store(db, path, response):
    raw, url, headers = response
    old = db.execute("SELECT fingerprint,passages FROM pages WHERE source=?", (path,)).fetchone()
    if raw is None and old:
        with db:
            db.execute("UPDATE pages SET checked=? WHERE source=?", (now(), path))
        return "unchanged"
    resolved = path_of(url)
    if not resolved or raw is None:
        raise ValueError("Missing page")
    meta, notes = extract(raw, resolved)
    if old and len(notes) * 2 < len(json.loads(old[1])):
        raise ValueError("Excessive loss of paragraphs")
    data = json.dumps(notes, ensure_ascii=False)
    key = digest(data)
    with db:
        db.execute(
            "INSERT OR REPLACE INTO pages VALUES(?,?,?,?,?,?,?)",
            (
                path,
                now(),
                headers.get("ETag", ""),
                headers.get("Last-Modified", ""),
                key,
                json.dumps(meta),
                data,
            ),
        )
    return "new" if not old else ("unchanged" if key == old[0] else "updated")


def passages(db):
    seen = set()
    rows = db.execute("SELECT checked,meta,passages FROM pages ORDER BY source")
    for checked, meta, items in rows:
        info = json.loads(meta)
        for note in json.loads(items):
            if note["id"] in seen:
                continue
            seen.add(note["id"])
            text = note["title"] + ". " + note["text"]
            yield note, dict(info, checked=checked), digest(MODEL + "\n" + text), text
            if len(seen) >= LIMIT:
                return


def pack(v):
    if len(v) != 384 or not all(isinstance(x, (float, int)) and math.isfinite(x) for x in v):
        raise ValueError("Invalid embedding")
    norm = math.sqrt(sum(x * x for x in v))
    if not norm or not math.isfinite(norm):
        raise ValueError("Invalid vector length")
    return struct.pack("<384f", *(x / norm for x in v))


def embed(texts):
    data = json.dumps(
        dict(model=MODEL, input=texts, keep_alive="90s", options={"num_thread": 2})
    ).encode()
    request = Request(
        "http://127.0.0.1:11434/api/embed", data, {"Content-Type": "application/json"}
    )
    with build_opener(ProxyHandler({}), NoRedirect()).open(request, timeout=90) as response:
        return json.loads(response.read(2_000_000))["embeddings"]


def index(db):
    known = {r[0] for r in db.execute("SELECT key FROM embeddings")}
    missing = [(key, text) for _, _, key, text in passages(db) if key not in known]
    for i in range(0, len(missing), 16):
        batch = missing[i : i + 16]
        vectors = embed([text for _, text in batch])
        if len(vectors) != len(batch):
            raise ValueError("Incomplete embedding batch")
        with db:
            db.executemany(
                "INSERT OR REPLACE INTO embeddings VALUES(?,?)",
                [(item[0], pack(v)) for item, v in zip(batch, vectors)],
            )
        if i % 128 == 0 or i + 16 >= len(missing):
            print(f"Local vectors {min(i+16,len(missing))}/{len(missing)}", flush=True)


def snapshot(db):
    data = dict(version=1, model=MODEL, built=now(), pages={}, notes=[])
    for note, info, key, _ in passages(db):
        path = info["path"]
        data["pages"][path] = info
        vector = db.execute("SELECT vector FROM embeddings WHERE key=?", (key,)).fetchone()
        note["v"] = base64.b64encode(vector[0]).decode() if vector else ""
        note["path"] = path
        data["notes"].append(note)
    return data


def publish(data, path):
    if not data["notes"] or len(data["notes"]) > LIMIT:
        raise ValueError("Refusing an empty or oversized library")
    body = json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode("utf8")
    raw = sha256(body).hexdigest().encode() + b"\n" + body
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as f:
        tmp = Path(f.name)
        try:
            f.write(raw)
            f.flush()
            os.fsync(f.fileno())
        except BaseException:
            f.close()
            tmp.unlink(missing_ok=True)
            raise
    try:
        if tmp.read_bytes() != raw:
            raise ValueError("Failed to verify library")
        os.replace(tmp, path)
    finally:
        tmp.unlink(missing_ok=True)


def refresh(db, args):
    global use_native
    use_native = False
    cert_blocked.clear()
    stats = {}
    try:
        paths = discover(lambda url: download(url)[0], args.limit)
    except (ValueError, OSError, HTTPException, ParseError) as err:
        print("Discovery unavailable, using starter URLs and cached sources:", err)
        paths = list(
            dict.fromkeys(SEEDS + [row[0] for row in db.execute("SELECT source FROM pages")])
        )[: args.limit]
    print(
        f"Checking {len(paths)} NASA pages. Existing good pages survive failed requests.",
        flush=True,
    )
    with ThreadPoolExecutor(max_workers=3) as pool:
        jobs = {}
        for path in paths:
            headers = plan(db, path, args.days)
            if headers is None:
                stats["cached"] = stats.get("cached", 0) + 1
            else:
                jobs[pool.submit(download, HOST + path, headers)] = path
        for i, future in enumerate(as_completed(jobs), 1):
            path = jobs[future]
            try:
                result = store(db, path, future.result())
            except (ValueError, OSError, HTTPException) as err:
                print("Skipped", path, str(err)[:150], flush=True)
                result = "skipped"
            stats[result] = stats.get(result, 0) + 1
            if i % 10 == 0:
                print(f"Fetched {i}/{len(jobs)}", flush=True)
    print("Pages:", stats, flush=True)


def once(args):
    CACHE.mkdir(parents=True, exist_ok=True)
    (CACHE / ".gdignore").touch()
    db = connect(CACHE / "library.sqlite3")
    try:
        if not args.offline:
            refresh(db, args)
        data = snapshot(db)
        count = len(data["notes"])
        if count < 10 or len(data["pages"]) < 3:
            raise ValueError("Insufficient valid text. Keeping the previous library.")
        if OUTPUT.exists():
            old = OUTPUT.read_bytes().partition(b"\n")
            if sha256(old[2]).hexdigest().encode() == old[0]:
                previous = len(json.loads(old[2])["notes"])
                if count < previous * 0.85:
                    raise ValueError("Unexpected library shrinkage. Existing library preserved.")
        # Commit a useful lexical snapshot before the optional embedding step.
        publish(data, OUTPUT)
        print(
            f"Saved {count} passages from {len(data['pages'])} pages. Keyword search is ready.",
            flush=True,
        )
        if not args.no_embed:
            try:
                index(db)
            except (ValueError, OSError, KeyError, TypeError, HTTPException) as err:
                print("Local embeddings paused:", str(err)[:160])
                print("For semantic search, run ollama pull all-minilm and retry with --offline.")
            data = snapshot(db)
            publish(data, OUTPUT)
        print(
            f"{sum(bool(n['v']) for n in data['notes'])}/{count} passages have vectors. Restart AETHER to load the library."
        )
    finally:
        db.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--limit", type=int, default=135, help="Maximum pages to check per run (3-150)"
    )
    parser.add_argument(
        "--days", type=int, default=7, help="Reuse cached pages for N days, 0 revalidates"
    )
    parser.add_argument("--offline", action="store_true", help="Use cached documents only")
    parser.add_argument("--no-embed", action="store_true", help="Skip new local embeddings")
    parser.add_argument(
        "--watch", action="store_true", help="Check daily while this terminal stays open"
    )
    args = parser.parse_args()
    if not 3 <= args.limit <= 150 or args.days < 0:
        parser.error("Choose 3-150 pages and nonnegative days.")
    while True:
        try:
            once(args)
        except (OSError, ValueError, sqlite3.Error, CertificateFailure) as err:
            if not args.watch:
                raise SystemExit(str(err))
            print("Will retry tomorrow:", err, flush=True)
        if not args.watch:
            break
        time.sleep(86400)


if __name__ == "__main__":
    main()

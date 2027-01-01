"""Run without internet, Godot or Ollama using python tools/test_atlas_import.py."""

from pathlib import Path
import json
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch
import atlas_import as a
import atlas_sources as sources

BODY = (
    "Stars spend most of their lives converting hydrogen into helium. "
    "This process releases the energy that makes a star shine."
)


def page(text=BODY):
    return (
        f'<meta property="article:published_time" content="2025-01-01">'
        f'<main><article><h1>Stars</h1><h2 class="wp-block-heading">Fusion</h2>'
        f'<p class="wp-block-paragraph">{text}</p>'
        f'<p class="wp-block-paragraph">{text}</p>'
        f'<p class="card">Advertisement {text}</p></article></main>'
    ).encode()


class ImportTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.db = a.connect(Path(folder.name) / "library.sqlite3")
        self.addCleanup(self.db.close)
        self.output = Path(folder.name) / "archive.json"

    def test_extraction(self):
        meta, chunks = a.extract(page(), "universe/stars/")
        self.assertEqual(len(chunks), 1)
        self.assertEqual(chunks[0]["text"], BODY)
        self.assertEqual(meta["published"], "2025-01-01")
        self.assertIn("Fusion", chunks[0]["title"])

    def test_scope(self):
        for bad in [
            "http://science.nasa.gov/moon/",
            "https://example.org/",
            sources.HOST + "../",
            sources.HOST + "%2e%2e/",
            sources.HOST + "foo/?secret",
        ]:
            self.assertFalse(sources.path_of(bad))
        with self.assertRaises(ValueError):
            a.Redirect().redirect_request(None, None, 302, "", {}, "https://example.org/")

    def test_discovery(self):
        def fetch(url):
            if url.endswith("wp-sitemap.xml"):
                return b"<sitemapindex><sitemap><loc>https://science.nasa.gov/wp-sitemap-posts-topic-1.xml</loc></sitemap></sitemapindex>"
            return b"<urlset><url><loc>https://science.nasa.gov/moon/tides/</loc></url><url><loc>https://science.nasa.gov/news/</loc></url></urlset>"

        paths = sources.discover(fetch)
        self.assertIn("moon/tides/", paths)
        self.assertNotIn("news/", paths)

    def test_refresh_and_rollback(self):
        def response(url, headers):
            return page(), url, {"ETag": "v1"}

        url = "universe/stars/"
        self.assertEqual(a.update(self.db, url, response, 0), "new")
        self.assertEqual(a.update(self.db, url, None, 7), "cached")
        self.assertEqual(a.update(self.db, url, response, 0), "unchanged")
        before = a.snapshot(self.db)
        for body in (b"", page("Too short"), page("Copyright NASA " + BODY)):
            with self.assertRaises(ValueError):
                a.update(self.db, url, lambda u, h: (body, u, {}), 0)
            self.assertEqual(a.snapshot(self.db)["notes"], before["notes"])

        def cached(u, h):
            self.assertEqual(h.get("If-None-Match"), "v1")
            return None, u, {}

        self.assertEqual(a.update(self.db, url, cached, 0), "unchanged")
        self.assertEqual(
            a.update(self.db, url, lambda u, h: (page(BODY + " More research."), u, {}), 0),
            "updated",
        )
        self.assertEqual(len(a.snapshot(self.db)["notes"]), 1)

    def test_embedding_and_atomic_publish(self):
        for path in ["universe/stars/", "sun/facts/"]:
            a.update(self.db, path, lambda u, h: (page(), u, {}), 0)
        self.assertEqual(len(a.snapshot(self.db)["notes"]), 1)
        with patch.object(a, "embed", return_value=[[1] * 384]) as model:
            a.index(self.db)
            a.index(self.db)
            self.assertEqual(model.call_count, 1)
        data = a.snapshot(self.db)
        self.assertTrue(data["notes"][0]["v"])
        a.publish(data, self.output)
        old = self.output.read_bytes()
        with self.assertRaises(ValueError):
            a.publish({"notes": []}, self.output)
        self.assertEqual(self.output.read_bytes(), old)
        with patch("os.replace", side_effect=OSError):
            with self.assertRaises(OSError):
                a.publish(data, self.output)
        self.assertEqual(self.output.read_bytes(), old)

    def test_failed_download_preserves_searchable_page(self):
        path = "universe/stars/"
        a.update(self.db, path, lambda url, h: (page(), url, {}), 0)
        before = a.snapshot(self.db)["notes"]
        with patch.object(a, "discover", return_value=[path]), patch.object(
            a, "download", side_effect=a.HTTPException("partial reply")
        ):
            a.refresh(self.db, SimpleNamespace(limit=5, days=0))
        self.assertEqual(a.snapshot(self.db)["notes"], before)

    def test_offline_and_shrink_guard(self):
        # Simulate three distinct pages in an existing SQLite cache.
        for i in range(3):
            url = f"mission/test-{i}/"
            raw = page().replace(
                b"</article>",
                b"".join(
                    f'<p class="wp-block-paragraph">{BODY} Example {i}-{j}.</p>'.encode()
                    for j in range(6)
                )
                + b"</article>",
            )
            a.update(self.db, url, lambda u, h: (raw, u, {}), 0)
        args = SimpleNamespace(offline=True, no_embed=True)
        with patch.object(a, "CACHE", self.output.parent), patch.object(
            a, "OUTPUT", self.output
        ), patch.object(a, "download", side_effect=AssertionError):
            a.once(args)
            before = self.output.read_bytes()
            with self.db:
                self.db.execute(
                    "UPDATE pages SET passages=json_remove(passages, '$[6]', '$[5]', '$[4]')"
                )
            with self.assertRaises(ValueError):
                a.once(args)
            self.assertEqual(before, self.output.read_bytes())

    def test_certificate_failure_stops_discovery(self):
        self.addCleanup(a.cert_blocked.clear)
        old = a.next_request
        self.addCleanup(setattr, a, "next_request", old)
        with patch.object(
            a, "verified_download", side_effect=a.CertificateFailure("expired")
        ) as fetch:
            with self.assertRaisesRegex(a.CertificateFailure, "Computer UTC"):
                a.refresh(self.db, SimpleNamespace(limit=135, days=0))
            self.assertTrue(a.cert_blocked.is_set())
            self.assertEqual(fetch.call_count, 1)
            self.assertEqual(a.snapshot(self.db)["notes"], [])

    def test_windows_retry_only_after_certificate_error(self):
        from urllib.error import URLError

        with patch.object(a, "use_native", False), patch.object(
            a, "WINDOWS_CURL", Path(__file__)
        ), patch.object(a, "build_opener") as opener, patch.object(
            a, "native_download", return_value=(b"ok", "", {})
        ) as native:
            opener.return_value.open.side_effect = URLError("offline")
            with self.assertRaises(URLError):
                a.verified_download(a.HOST + "moon/", {})
            native.assert_not_called()
            opener.return_value.open.side_effect = URLError(
                a.ssl.SSLCertVerificationError("expired")
            )
            self.assertEqual(a.verified_download(a.HOST + "moon/", {})[0], b"ok")
            native.assert_called_once()

    def test_native_uses_https_and_validates_redirects(self):
        def run(cmd, capture_output):
            self.assertEqual(cmd[1], "--disable")
            self.assertEqual(cmd[cmd.index("--proto") + 1], "=https")
            self.assertTrue(set(cmd).isdisjoint({"--insecure", "-k", "-L", "--location"}))
            Path(cmd[cmd.index("--dump-header") + 1]).write_bytes(
                b"HTTP/2 302\r\nLocation: https://example.org/\r\n\r\n"
            )
            return SimpleNamespace(returncode=0, stdout=b"302")

        with patch.object(a.subprocess, "run", side_effect=run) as request:
            with self.assertRaises(ValueError):
                a.native_download(a.HOST + "moon/", {})
            self.assertEqual(request.call_count, 1)
        with patch.object(
            a.subprocess, "run", return_value=SimpleNamespace(returncode=60, stderr=b"expired")
        ):
            with self.assertRaises(a.CertificateFailure):
                a.native_download(a.HOST + "moon/", {})

    def test_bad_vector(self):
        for v in [[], [0] * 384, [1] * 383, [float("nan")] * 384]:
            with self.assertRaises(ValueError):
                a.pack(v)


if __name__ == "__main__":
    unittest.main()

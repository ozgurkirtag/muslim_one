import unittest
from unittest.mock import patch
from play import release


class PlayTests(unittest.TestCase):
    def setUp(self):
        self.calls = []
        self.releases = []
        self.version = release.metadata()[0]

        def api(method, path, body=None):
            self.calls.append((method, path, body))
            if path == release.EDITS:
                return {"id": "test"}
            if method == "GET":
                return {"releases": self.releases}
            if path.startswith("/upload"):
                return {"versionCode": int(self.version)}
            return {}

        mock = patch.object(release, "api", api)
        mock.start()
        self.addCleanup(mock.stop)

    def test_listing_never_commits(self):
        release.run("validate-tr")
        self.assertEqual([c[0] for c in self.calls], ["POST", "PATCH", "POST", "DELETE"])
        self.assertTrue(self.calls[1][1].endswith("/listings/tr-TR"))
        self.assertTrue(self.calls[2][1].endswith(":validate"))

    @patch("pathlib.Path.read_bytes", return_value=b"test")
    def test_only_internal_draft(self, _):
        release.run("internal-draft")
        put, = [c for c in self.calls if c[0] == "PUT"]
        self.assertTrue(put[1].endswith("/tracks/internal"))
        self.assertEqual(put[2]["releases"][0]["status"], "draft")
        self.assertTrue(self.calls[-1][1].endswith(":commit"))

    def test_preserve_existing_draft(self):
        self.releases = [{"status": "draft"}]
        with self.assertRaises(RuntimeError):
            release.run("internal-draft")
        self.assertEqual(self.calls[-1][0], "DELETE")

    def test_reject_production(self):
        with self.assertRaises(ValueError):
            release.run("production")
        self.assertFalse(self.calls)

import os
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase
from unittest.mock import patch

from tools import serve


class CampHost(TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.saved = Path(tmp.name) / "activation-url.txt"

    @patch.dict(os.environ, VIBE_ACTIVATION_URL="")
    def test_remember_and_replace_address(self):
        with patch("builtins.input", side_effect=["https://a.example/", "", "https://b.example"]):
            self.assertEqual(serve.camp_url(self.saved), "https://a.example")
            self.assertEqual(serve.camp_url(self.saved), "https://a.example")
            self.assertEqual(serve.camp_url(self.saved), "https://b.example")

    def test_bad_address_does_not_replace_previous(self):
        with patch.dict(os.environ, VIBE_ACTIVATION_URL="https://cards.example"):
            serve.camp_url(self.saved)
        for value in ("http://127.0.0.1:9181", "https://bad.example/?code=abc", "not-a-url"):
            with patch.dict(os.environ, VIBE_ACTIVATION_URL=value), self.assertRaises(SystemExit):
                serve.camp_url(self.saved)
        self.assertEqual(self.saved.read_text().strip(), "https://cards.example")

    @patch("tools.serve.subprocess.check_output", return_value="4.8.stable")
    def test_incomplete_export_stops_before_launch(self, version):
        with self.assertRaisesRegex(SystemExit, "index.html"):
            serve.check_host("godot", self.saved.parent)

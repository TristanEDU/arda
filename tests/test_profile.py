"""Dock and bar restoration across theme changes."""
import importlib.util
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


class ProfileTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.enterContext(patch.dict(os.environ, {"HOME": temp.name}, clear=True))
        spec = importlib.util.spec_from_file_location("westlands_profile", ROOT / "desktop/profile.py")
        self.p = p = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(p)
        for path in (p.CONFIG.parent, p.DESK, p.BAR.parent):
            path.mkdir(parents=True, exist_ok=True)
        self.source = '{ "idle": {"lock": 300}, "dock": {"visibility": "auto", "pinned": ["folio"]} }\n'
        p.CONFIG.write_text(self.source)

        def toggle(hidden):
            if hidden:
                p.BAR.touch()
            else:
                p.BAR.unlink()

        self.enterContext(patch.object(p, "toggle", side_effect=toggle))

    def test_restoration_is_exact_and_idempotent(self):
        p = self.p
        p.entering()
        p.entering()
        self.assertTrue(p.BAR.exists())
        self.assertEqual(json.loads(p.CONFIG.read_text())["idle"]["lock"], 300)
        p.leaving()
        p.leaving()
        self.assertEqual(p.CONFIG.read_text(), self.source)
        self.assertFalse(p.BAR.exists())

    def test_user_edits_survive(self):
        p = self.p
        p.BAR.touch()
        p.entering()
        now = json.loads(p.CONFIG.read_text())
        now["idle"]["lock"] = 127
        now["dock"]["pinned"].append("example")
        p.CONFIG.write_text(json.dumps(now))
        p.leaving()
        now["dock"]["visibility"] = "auto"
        self.assertEqual(json.loads(p.CONFIG.read_text()), now)
        self.assertTrue(p.BAR.exists())

    def test_user_visibility_wins(self):
        p = self.p
        p.entering()
        now = json.loads(p.CONFIG.read_text())
        now["dock"]["visibility"] = "always"
        p.CONFIG.write_text(json.dumps(now))
        p.BAR.unlink()
        p.leaving()
        self.assertEqual(json.loads(p.CONFIG.read_text()), now)
        self.assertFalse(p.BAR.exists())

    def test_absent_values(self):
        p = self.p
        for initial in ({}, {"dock": {}}, {"dock": {"visibility": "hidden"}}):
            p.CONFIG.write_text(json.dumps(initial))
            p.entering()
            edited = json.loads(p.CONFIG.read_text())
            edited["notifications"] = {"doNotDisturb": True}
            p.CONFIG.write_text(json.dumps(edited))
            p.leaving()
            self.assertEqual(json.loads(p.CONFIG.read_text()),
                             dict(initial, notifications={"doNotDisturb": True}))
        p.CONFIG.unlink()
        p.entering()
        p.leaving()
        self.assertFalse(p.CONFIG.exists())

    def test_symlinked_config_is_untouched(self):
        p = self.p
        real = p.HOME / "managed.json"
        p.CONFIG.rename(real)
        p.CONFIG.symlink_to(real)
        with self.assertRaises(ValueError):
            p.entering()
        self.assertTrue(p.CONFIG.is_symlink())
        self.assertEqual(real.read_text(), self.source)
        self.assertFalse(p.BAR.exists())

    def test_no_surface_no_hidden_controls(self):
        p = self.p
        with patch.object(p, "ours", return_value=True), patch.object(p.sp, "run"), \
                patch.object(p, "ready", return_value=False):
            p.main()
        self.assertFalse(p.BAR.exists())
        self.assertEqual(p.CONFIG.read_text(), self.source)

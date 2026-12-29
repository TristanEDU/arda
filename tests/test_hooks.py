"""Run the optional event manager with a synthetic home and no external bus."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

TOOL = Path(__file__).resolve().parents[1] / "desktop/hooks"


class HookTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name) / "test home"
        self.file = self.home / ".codex/hooks.json"
        self.file.parent.mkdir(parents=True)
        self.signals = self.home / ".local/share/westlands/signals"

    def invoke(self, action, ok=True):
        result = subprocess.run([sys.executable, "-IB", TOOL, action], capture_output=True, text=True,
                                timeout=4, env={"HOME": str(self.home), "PATH": "/usr/bin"})
        self.assertEqual(result.returncode == 0, ok, result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    def test_unrelated_hook_and_settings_retained(self):
        original = {"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "true"}]}]},
                    "settings": ["test"]}
        self.file.write_text(json.dumps(original))
        self.invoke("stage")
        saved = self.file.read_bytes()
        self.invoke("stage")
        self.invoke("check")
        self.assertEqual(saved, self.file.read_bytes())
        self.assertEqual(len(json.loads(saved)["hooks"]["Stop"]), 2)
        self.assertEqual(len(list(self.signals.glob("*/codex_signal.py"))), 1)
        self.invoke("unstage")
        self.assertEqual(json.loads(self.file.read_bytes()), original)
        self.invoke("check", ok=False)
        self.invoke("unstage")
        self.assertEqual(json.loads(self.file.read_bytes()), original)

    def test_unrecognized_data_is_preserved(self):
        for text in ('{', '[]', '{"hooks":[]}', '{"hooks":{"Stop":"extra"}}'):
            self.file.write_text(text)
            self.invoke("stage", ok=False)
            self.assertEqual(self.file.read_text(), text)
        self.assertFalse(self.signals.exists())

    def test_linked_signals_or_hook_file_is_untouched(self):
        outside = self.home / "external"
        outside.mkdir()
        self.signals.parent.mkdir(parents=True)
        self.signals.symlink_to(outside)
        self.invoke("stage", ok=False)
        self.assertEqual(list(outside.iterdir()), [])
        self.assertFalse(self.file.exists())
        self.signals.unlink()
        self.file.symlink_to(outside / "absent")
        self.invoke("stage", ok=False)
        self.assertFalse((outside / "absent").exists())

    def test_edited_or_duplicate_events_cannot_be_unstaged(self):
        self.invoke("stage")
        saved = self.file.read_bytes()
        for duplicate in (True, False):
            event = json.loads(saved)
            group = event["hooks"]["Stop"]
            if duplicate:
                group.append(group[0])
            else:
                group[0]["hooks"][0]["timeout"] = 3
            original = json.dumps(event)
            self.file.write_text(original)
            self.invoke("unstage", ok=False)
            self.assertEqual(self.file.read_text(), original)

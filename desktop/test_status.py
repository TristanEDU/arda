from pathlib import Path
import json
import os
import tempfile
import time
import unittest
from usage import agents, percentage, identify


class Snapshot(unittest.TestCase):
    def test_only_redacted_fields_and_only_present_agents(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)
            data = {"name": "not for display", "accountName": "private", "ready": True,
                    "limits": [{"percent": .24}], "recentDays": [{"title": "private"}]}
            (path/"codex.json").write_text(json.dumps(data))
            (path/"grok.json").write_text('{"ready":false}')
            (path/"pi.json").symlink_to(path/"codex.json")
            (path/"unknown.json").write_text(json.dumps(data))
            items = agents(path, time.time())
            self.assertEqual(len(items), 1)
            self.assertEqual(set(items[0]), {"id", "label", "used", "installed"})
            self.assertEqual(items[0]["used"], 24)
            self.assertNotIn("private", json.dumps(items))
            os.utime(path/"codex.json", (1, 1))
            self.assertEqual(agents(path, time.time())[0]["used"], -1)

    def test_bad_entries_do_not_hide_a_valid_limit(self):
        now = time.time()
        data = {"limits": [{"percent": "NaN"}, {}, {"percent": .92, "resetsAt": now*1000+60000}]}
        self.assertEqual(percentage(data, now), 92)
        self.assertEqual(percentage({"limits": "bad"}, now), -1)
        self.assertEqual(percentage({**data, "limitsStale": True}, now), -1)

    def test_generic_terminal_identity_is_conservative(self):
        with tempfile.TemporaryDirectory() as tmp:
            proc = Path(tmp)
            task = proc/"4321"/"task"/"5534"
            task.mkdir(parents=True)
            (task/"children").write_text("721 3205")
            (proc/"721").mkdir()
            (proc/"721"/"comm").write_text("codex")
            (proc/"3205").mkdir()
            command = proc/"3205"/"comm"
            command.write_text("private-other")
            self.assertEqual(identify(["..", "4321"], proc),
                             {"4321": {"id": "codex", "worker": 721}})
            (proc/"721"/"stat").write_text("721 (some ) text) S " + "0 " * 18 + "85002 0")
            self.assertEqual(identify(["4321"], proc),
                             {"4321": {"id": "codex", "worker": 721, "birth": "85002"}})
            command.write_text("grok")
            self.assertEqual(identify(["4321"], proc), {})
            items = agents(proc, 10, ["codex", "grokbot", "invalid"])
            self.assertEqual([x["id"] for x in items], ["codex", "grokbot"])
            self.assertTrue(all(x["used"] == -1 for x in items))

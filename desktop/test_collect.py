import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from collect import files_for_release, project_indexes


class EngineAssets(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)
        self.room, self.src = base / "room", base / "src"
        self.room.mkdir()
        self.cache = self.src / ".godot/imported"
        self.cache.mkdir(parents=True)
        self.stem = "ink.png-" + "2" * 32
        self.output = self.cache / (self.stem + ".bptc.ctex")
        self.output.write_bytes(b"bptc")
        self.file = self.room / "ink.png"
        self.file.write_bytes(b"ink")
        data = ""
        for key, path in (("source", self.file), ("dest", self.output)):
            data += f'{key}_md5="{hashlib.md5(path.read_bytes()).hexdigest()}"\n'
        (self.cache / (self.stem + ".md5")).write_text(data)
        self.settings("res://.godot/imported/" + self.output.name)

    def settings(self, name):
        for root in self.room, self.src:
            (root / "ink.png.import").write_text("dest_files=" + json.dumps([name]) + "\n")

    def select(self):
        return files_for_release(self.room, self.src)

    def test_omit_retired_variant(self):
        (self.cache / (self.stem + ".ctex")).write_bytes(b"old")
        self.assertEqual(self.select(), [self.output])

    def test_template_requires_class_list_even_when_empty(self):
        with self.assertRaisesRegex(ValueError, "class_cache"):
            list(project_indexes(self.src))
        classes = self.cache.parent / "global_script_class_cache.cfg"
        classes.write_text("list=[]\n")
        (self.cache.parent / "editor_metadata.cfg").write_text("local")
        self.assertEqual(list(project_indexes(self.src)), [classes])
        uid = self.cache.parent / "uid_cache.bin"
        uid.write_bytes(b"ids")
        self.assertEqual(list(project_indexes(self.src)), [classes, uid])
        classes.unlink()
        classes.symlink_to(uid)
        with self.assertRaisesRegex(ValueError, "class_cache"):
            list(project_indexes(self.src))

    def test_stale_source(self):
        self.file.write_bytes(b"new ink")
        with self.assertRaisesRegex(ValueError, "Stale source"):
            self.select()

    def test_incomplete_import(self):
        self.output.write_bytes(b"")
        with self.assertRaisesRegex(ValueError, "Stale dest"):
            self.select()

    def test_change_after_archive(self):
        (self.src / "ink.png.import").write_text("unrelated")
        with self.assertRaisesRegex(ValueError, "changed import"):
            self.select()

    def test_reject_external_resource(self):
        self.settings("res://.godot/imported/../other/" + self.output.name)
        with self.assertRaisesRegex(ValueError, "Invalid"):
            self.select()

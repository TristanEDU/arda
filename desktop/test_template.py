"""The study always has a route back to the ordinary renderer."""
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import layer


class RendererSelection(unittest.TestCase):
    def setUp(self):
        home = TemporaryDirectory()
        self.addCleanup(home.cleanup)
        self.root = Path(home.name)
        self.custom = self.root/"runtime/renderer"
        self.official = self.root/"runtime/godot"
        self.flag = self.root/".local/state/omarchy/westlands/official"
        self.custom.mkdir(parents=True)
        self.flag.parent.mkdir(parents=True)
        self.binary = self.custom/"godot"
        digests = {}
        for name in layer.TEMPLATE:
            data = name.encode()
            (self.custom/name).write_bytes(data)
            digests[name] = sha256(data).hexdigest()
        self.binary.chmod(0o700)
        for child in (patch.object(layer, "ROOT", self.root),
                      patch.object(Path, "home", return_value=self.root),
                      patch.object(layer, "TEMPLATE", digests)):
            child.start()
            self.addCleanup(child.stop)

    def test_recovery(self):
        self.assertEqual(layer.renderer(), self.binary)
        self.flag.touch()
        self.assertEqual(layer.renderer(), self.official)
        self.flag.unlink()
        self.binary.write_bytes(b"other")
        self.assertEqual(layer.renderer(), self.official)

    def test_permissions(self):
        self.binary.chmod(0o600)
        self.assertEqual(layer.renderer(), self.official)
        self.binary.chmod(0o720)
        self.assertEqual(layer.renderer(), self.official)
        self.binary.chmod(0o700)
        self.assertEqual(layer.renderer(), self.binary)
        self.binary.rename(self.official)
        self.assertEqual(layer.renderer(), self.official)
        self.binary.symlink_to(self.official)
        self.assertEqual(layer.renderer(), self.official)

    def test_missing_credits(self):
        (self.custom/"LICENSE.txt").unlink()
        self.assertEqual(layer.renderer(), self.official)

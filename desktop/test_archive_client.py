"""Opting in must not shadow Files or route work through a stale release."""
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import os
import unittest
from unittest.mock import patch
import archive_client as client


class OpenFiles(unittest.TestCase):
    def setUp(self):
        temp=TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home=Path(temp.name)
        self.release=self.home/".local/share/westlands/releases"/("a"*40)
        self.state=self.home/".local/state/omarchy"
        self.desk=self.state/"westlands"
        for path in [self.release/"art",self.release/"runtime",self.desk,self.state/"current"]:
            path.mkdir(parents=True)
        (self.release/"revision").write_text(self.release.name)
        self.current=self.state/"current/theme.name"
        self.current.write_text("lord-of-the-rings\n")
        self.active=self.desk/"active"
        self.active.symlink_to(self.release)
        self.file=self.release/"art"/"door.png"
        self.file.write_bytes(b"engraving")
        self.bin=self.release/"runtime/folio"
        self.bin.write_bytes(b"test binary")
        self.bin.chmod(0o700)
        self.digest=sha256(b"test binary").hexdigest()
        self.patch(client.Path,"home",return_value=self.home)
        self.patch(client,"RELEASE",self.release)
        self.patch(client,"ART",{"door.png":sha256(b"engraving").hexdigest()})
        self.patch(client,"which",side_effect=lambda name:"/usr/bin/"+name)
        self.match=self.patch(client,"variant",return_value=True)

    def patch(self,owner,name,*args,**kwargs):
        p=patch.object(owner,name,*args,**kwargs)
        self.addCleanup(p.stop)
        return p.start()

    def test_gate(self):
        self.assertEqual(client.program(),str(self.bin))
        self.match.return_value=False
        self.assertEqual(client.program(),"folio")
        self.match.return_value=True
        self.current.write_text("other\n")
        self.assertEqual(client.program(),"folio")
        self.current.write_text("lord-of-the-rings\n")
        (self.desk/"plain").touch()
        self.assertEqual(client.program(),"folio")
        (self.desk/"plain").unlink()
        self.assertEqual(client.program(),str(self.bin))
        self.active.unlink()
        self.active.symlink_to(self.home)
        self.assertEqual(client.program(),"folio")

    def test_art_and_revision(self):
        self.file.write_bytes(b"changed")
        self.assertEqual(client.program(),"folio")
        self.file.write_bytes(b"engraving")
        (self.release/"revision").write_text("a"*39+"b")
        self.assertEqual(client.program(),"folio")

    def test_binary(self):
        self.assertTrue(client.matches(self.bin,self.digest))
        self.bin.chmod(0o720)
        self.assertFalse(client.matches(self.bin,self.digest))
        self.bin.chmod(0o700)
        alternative=self.bin.with_name("link")
        alternative.symlink_to(self.bin)
        self.assertFalse(client.matches(alternative,self.digest))
        self.bin.write_bytes(b"later")
        self.assertFalse(client.matches(self.bin,self.digest))

    def test_personal_launcher_wins(self):
        with patch.object(client,"which",return_value=str(self.home/"bin/folio")):
            self.assertEqual(client.program(),"folio")
        with patch.object(client,"which",side_effect=lambda cmd:"/usr/bin/folio" if cmd=="folio" else str(self.home/"bin"/cmd)):
            self.assertEqual(client.program("omarchy-launch-files"),"folio")

    def test_omarchy_login_alias(self):
        for name,digest in client.LAUNCHERS.items():
            installed=Path("/usr/bin")/name
            alias=Path("/usr/share/omarchy/bin")/name
            with self.subTest(name=name), patch.object(client,"which",return_value=str(alias)), \
                 patch.object(Path,"resolve",return_value=installed) as target, \
                 patch.object(client,"matches",return_value=True) as valid:
                self.assertTrue(client.packaged_launcher(name))
                valid.assert_called_once_with(installed,digest)
                valid.return_value=False
                self.assertFalse(client.packaged_launcher(name))
                valid.return_value=True
                target.return_value=self.home/"bin"/name
                self.assertFalse(client.packaged_launcher(name))
                with patch.object(client,"which",return_value=str(self.home/"bin"/name)):
                    target.return_value=installed
                    self.assertFalse(client.packaged_launcher(name))

    def test_cwd_stays_one_argument(self):
        with patch.object(client,"program",return_value=str(self.bin)), \
             patch("subprocess.check_output",return_value=b"/home/test/Tea & biscuits\n"), \
             patch.object(os,"execvp",side_effect=SystemExit) as launch, \
             self.assertRaises(SystemExit):
            client.launch(True)
        launch.assert_called_once_with("setsid",["setsid","uwsm-app","--",str(self.bin),"/home/test/Tea & biscuits"])

    def test_lookup_lost(self):
        with patch.object(client,"program",return_value=str(self.bin)), \
             patch("subprocess.check_output",side_effect=FileNotFoundError), \
             patch.object(os,"execlp",side_effect=SystemExit) as launch, \
             self.assertRaises(SystemExit):
            client.launch(True)
        launch.assert_called_once_with("omarchy-launch-files-cwd","omarchy-launch-files-cwd")

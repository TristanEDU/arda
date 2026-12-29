from pathlib import Path
import socket
import tempfile
import unittest
from unittest.mock import patch

from porter import Keeper, locked, why_evict
from layer import LAYER, Role, packet, words, string


class Handoff(unittest.TestCase):
    def test_detach_only_at_safe_boundary(self):
        r = Role()
        r.request(1, 1, words(2))
        r.event(2, 0, words(7)+string(LAYER)+words(4))
        r.request(2, 0, words(10)+string("xdg_wm_base")+words(6,3))
        r.request(3, 2, words(8,6))
        r.request(8, 1, words(9))
        r.event(8, 0, words(15,1536,864))
        r.request(6, 1, words(19,0,0))
        self.assertEqual(r.hide(), b"")
        r.request(6, 6, b"")
        r.expect(52)
        r.focused.add(37)
        blank = r.hide()
        self.assertIn(packet(8,4,words(0)), blank)
        self.assertTrue(blank.endswith(packet(6,1,words(0,0,0))+packet(6,6)))
        self.assertFalse(r.focused or r.can_wake or r.waiting)
        self.assertEqual(r.hide(), b"")
        with tempfile.TemporaryDirectory() as tmp:
            begin = r.remap(Path(tmp)/"fresh")
            self.assertTrue(begin.endswith(packet(6,6)))
            self.assertNotIn(packet(6,1,words(19,0,0)), begin)
            self.assertFalse(r.configured)
            r.event(8,0,words(16,1536,864))
            self.assertTrue(r.configured)
            self.assertEqual(r.size,(1536,864))
            self.assertFalse(r.committed)
            self.assertEqual(r.keys,0)

    def test_lock_query_fails_closed(self):
        with patch("porter.sp.run", side_effect=OSError()):
            self.assertTrue(locked())
        with patch("porter.sp.run") as run:
            run.return_value.returncode=0
            for data in (b"",b"true",b"no"):
                run.return_value.stdout=data
                self.assertTrue(locked())
            run.return_value.stdout=b"false\n"
            self.assertFalse(locked())

    def test_lifetime_and_reconnect(self):
        a,b = socket.socketpair()
        with a,b,patch("porter.CLOCK",return_value=30.),patch("porter.locked",return_value=False) as lock,patch("porter.why_evict",return_value="") as reason:
            owner = Keeper(Path("/project"),a,0,None,b"")
            owner.screen=(1536,864)
            owner.deadline=29.
            self.assertEqual(owner.invalid(owner.screen),"expired")
            owner.deadline=48.
            self.assertEqual(owner.invalid(owner.screen),"")
            self.assertEqual(lock.call_count,1)
            lock.return_value=True
            self.assertEqual(owner.invalid(owner.screen,True),"locked")
            self.assertEqual(owner.invalid((1220,762),True),"display")
            reason.return_value="battery"
            self.assertEqual(owner.invalid(owner.screen,True),"battery")

    def test_project_never_inhibits(self):
        project=Path(__file__).resolve().parents[1]/"study/project.godot"
        self.assertIn("window/energy_saving/keep_screen_on=false",project.read_text().split("[display]")[1].split("[")[0])

    def test_eviction(self):
        with tempfile.TemporaryDirectory() as temp, patch("porter.Path.home",return_value=Path(temp)):
            root=Path(temp)/"releases"/"this"
            root.mkdir(parents=True)
            state=Path(temp)/".local/state/omarchy/westlands"
            state.mkdir(parents=True)
            (state/"active").symlink_to(root.parent)
            self.assertEqual(why_evict(root),"release")
            (state/"no-reuse").touch()
            self.assertEqual(why_evict(root),"disabled")
            (state/"no-reuse").unlink()
            (state/"active").unlink()
            (state/"active").symlink_to(root)
            with patch("porter.Path.read_text",return_value="MemAvailable: 3021000 kB"):
                self.assertEqual(why_evict(root),"memory")
            with patch("porter.Path.read_text",side_effect=["MemAvailable: 6112100 kB","full avg10=2.40"]):
                self.assertEqual(why_evict(root),"pressure")

import array
import json
import os
from pathlib import Path
import socket
import tempfile
import unittest

from layer import LAYER, Role, Stream, packet, string, words
from usage import peak


class Desktop(unittest.TestCase):
    def setUp(self):
        self.role = Role()
        self.role.request(1,1,words(2))
        self.role.event(2,0,words(7)+string(LAYER)+words(4))

    def test_bottom_with_on_demand_input(self):
        r = self.role
        bind = r.request(2,0,words(10)+string("xdg_wm_base")+words(6,3))
        self.assertEqual(bind,packet(2,0,words(7)+string(LAYER)+words(4,3)))
        layer = r.request(3,2,words(8,6))
        self.assertTrue(layer.startswith(packet(3,0,words(8,6,0,1)+string("westlands-study"))))
        self.assertIn(packet(8,4,words(2)),layer)
        self.assertIn(packet(8,1,words(15)),layer)
        r.request(8,1,words(9))
        self.assertEqual(r.event(8,0,words(41,1920,1080)),packet(9,0,words(1920,1080,4,2))+packet(8,0,words(41)))
        self.assertEqual(r.request(8,4,words(41)),packet(8,6,words(41)))
        self.assertEqual(r.event(8,1,b""),packet(9,1))
        self.assertEqual(r.request(9,0,b""),packet(9,1))
        self.assertEqual(r.request(8,0,b""),packet(8,7))
        self.assertRaises(RuntimeError,r.request,3,2,words(18,16))

    def test_keyboard_uses_child_commit(self):
        r=self.role
        self.assertEqual(r.keyboard(True),b"")
        r.request(2,0,words(10)+string("xdg_wm_base")+words(6,3))
        self.assertIn(packet(8,4,words(0)),r.request(3,2,words(8,6)))
        self.assertEqual(r.keyboard(True),b"")
        self.assertEqual(r.keyboard(False),packet(8,4,words(2)))
        self.assertEqual(r.keyboard(True),packet(8,4,words(0)))

    def test_repeated_scale_allows_immediate_return(self):
        r=self.role
        r.request(2,0,words(10)+string("xdg_wm_base")+words(6,3))
        r.request(3,2,words(8,6))
        r.request(2,0,words(11)+string("wp_viewporter")+words(1,30))
        r.request(30,1,words(31,6))
        r.request(31,2,words(1536,864))
        r.request(6,8,words(1))
        self.assertFalse(r.can_wake)
        r.request(6,6,b"")
        r.request(6,8,words(1))
        r.request(31,2,words(1536,864))
        self.assertEqual(r.keyboard(False,entering=True),packet(8,4,words(1))+packet(6,6))
        r.request(31,2,words(1280,720))
        r.request(6,8,words(1))
        self.assertEqual(r.keyboard(False),packet(8,4,words(2)))
        r.request(6,6,b"")
        r.request(6,8,words(2))
        self.assertFalse(r.can_wake)
        r.request(6,6,b"")
        r.request(6,8,words(2))
        self.assertTrue(r.can_wake)
        r.request(6,1,words(41,0,0))
        r.request(6,8,words(2))
        self.assertFalse(r.can_wake)
        r.request(6,6,b"")
        r.request(31,0,b"")
        self.assertFalse(r.can_wake)
        self.assertNotIn(31,r.viewports)

    def test_explicit_entry_is_reversible(self):
        r = self.role
        r.request(2,0,words(10)+string("xdg_wm_base")+words(6,3))
        r.request(3,2,words(8,6))
        r.request(6,6,b"")
        self.assertEqual(r.keyboard(False,entering=True),packet(8,4,words(1))+packet(6,6))
        self.assertEqual(r.keyboard(False),packet(8,4,words(2))+packet(6,6))
        r.keyboard(False,entering=True)
        self.assertEqual(r.keyboard(True),packet(8,4,words(0))+packet(6,6))
        self.assertEqual(r.keyboard(True,entering=True),b"")

    def test_focus_tracks_only_desktop_entry(self):
        r=self.role
        r.request(2,0,words(10)+string("xdg_wm_base")+words(6,3))
        r.request(3,2,words(8,6))
        r.request(2,0,words(11)+string("wl_seat")+words(7,30))
        r.request(30,1,words(31))
        for obj, op, args in ((31,1,words(5,8,0)), (32,1,words(5,6,0)), (31,3,words(5,4,3,2))):
            self.assertEqual(r.event(obj,op,args),packet(obj,op,args))
            self.assertFalse(r.focused)
        body=words(5,6,0)
        self.assertEqual(r.event(31,1,body),packet(31,1,body))
        self.assertEqual(r.focused,{31})
        r.event(31,2,words(6,6))
        self.assertFalse(r.focused)
        r.event(31,1,body)
        r.event(1,1,words(31))
        self.assertFalse(r.focused)
        self.assertFalse(r.keyboards)
        r.event(31,1,body)
        self.assertFalse(r.focused)

    def test_brief_entry_releases_exclusive_without_granting_focus(self):
        r=self.role
        r.wl_surface=6
        r.surface=8
        r.keyboards={31}
        r.keyboard(False,entering=True)
        r.event(31,1,words(5,6,0))
        r.event(31,2,words(6,6))
        self.assertFalse(r.entered())   # the renderer still owes a commit
        r.request(6,6,b"")
        self.assertTrue(r.entered())
        self.assertFalse(r.focused)
        self.assertFalse(r.offer())
        self.assertEqual(r.keyboard(False),packet(8,4,words(2))+packet(6,6))
        self.assertFalse(r.entered())
        self.assertFalse(r.offer())
        r.keyboard(False,entering=True)
        self.assertFalse(r.entered())
        r.event(31,1,words(7,8,0))    # other surface
        self.assertFalse(r.entered())
        r.event(31,1,words(8,6,0))
        r.event(31,2,words(9,6))
        self.assertTrue(r.entered())
        r.keyboard(True)
        self.assertTrue(r.released())
        self.assertFalse(r.entered())

    def test_book_waits_for_commit_and_both_keyboards(self):
        r=self.role
        r.wl_surface=6
        r.surface=8
        r.keyboards={31,32}
        for keyboard in r.keyboards:
            r.event(keyboard,1,words(5,6,0))
        r.keyboard(True)
        self.assertFalse(r.released())
        r.event(31,2,words(6,6))
        r.request(6,6,b"")
        self.assertFalse(r.released())
        r.event(32,2,words(7,6))
        self.assertTrue(r.released())
        r.keyboard(False)
        self.assertFalse(r.released())

    def test_book_waits_for_a_late_buffer_even_if_the_keyboard_left(self):
        r=self.role
        r.wl_surface=6
        r.surface=8
        r.keyboards={31}
        r.request(6,6,b"")
        r.event(31,1,words(5,6,0))
        r.request(6,1,words(41,0,0))
        self.assertEqual(r.keyboard(True),packet(8,4,words(0)))
        r.event(31,2,words(6,6))
        self.assertFalse(r.released())
        r.request(7,6,b"")
        self.assertFalse(r.released())
        r.request(6,6,b"")
        self.assertTrue(r.released())

    def test_stand_requires_a_new_buffer_and_its_own_frame_callback(self):
        r=self.role
        r.wl_surface=6
        r.surface=8
        r.request(6,3,words(15))
        r.expect(22)
        r.request(6,1,words(99,0,0))
        r.request(6,6,b"")
        r.event(15,0,words(1))
        r.request(6,3,words(16))
        r.keyboard(True)
        r.event(16,0,words(1))
        r.request(7,3,words(17))
        r.request(6,1,words(99,0,0))
        r.request(6,3,words(18))
        r.request(6,6,b"")
        r.event(17,0,words(1))
        r.event(1,1,words(18))
        r.event(18,0,words(1))
        self.assertEqual(r.completed,0)
        r.request(6,3,words(19))
        r.request(6,1,words(99,0,0))
        r.request(6,6,b"")
        self.assertEqual(r.event(19,0,words(2)),packet(19,0,words(2)))
        self.assertEqual(r.completed,22)
        self.assertEqual(r.waiting,0)

    def test_wait_for_stand_can_be_cancelled(self):
        r=self.role
        r.wl_surface=6
        r.expect(5)
        r.request(6,3,words(15))
        r.request(6,1,words(22,0,0))
        r.request(6,6,b"")
        r.expect()
        r.event(15,0,words(1))
        self.assertEqual(r.completed,0)

    def test_decoration_and_retired_ids(self):
        r=self.role
        r.request(2,0,words(22)+string("zxdg_decoration_manager_v1")+words(1,4))
        r.request(2,0,words(10)+string("xdg_wm_base")+words(6,3))
        r.request(3,2,words(8,6))
        r.request(8,1,words(9))
        r.request(4,1,words(11,9))
        self.assertTrue(r.event(8,0,words(11,1536,864)).startswith(packet(11,0,words(2))))
        self.assertFalse(r.event(8,0,words(12,1536,864)).startswith(packet(11,0,words(2))))
        r.event(1,1,words(11))
        self.assertEqual(r.request(11,5,b""),packet(11,5))

    def test_fragmented_frame_and_descriptor(self):
        stream=Stream(self.role.request)
        self.addCleanup(stream.close)
        one,two=socket.socketpair()
        three,four=socket.socketpair()
        for sock in (one,two,three,four):
            self.addCleanup(sock.close)
            sock.settimeout(1)
        msg=packet(7,1,words(4,6))
        with tempfile.TemporaryFile() as f:
            f.write(b"buffer")
            f.flush()
            one.sendmsg([msg[:7]],[(socket.SOL_SOCKET,socket.SCM_RIGHTS,array.array("i",[f.fileno()]))])
            stream.relay(two,three)
            one.sendall(msg[7:]+msg)
            stream.relay(two,three)
            result,anc,_,_=four.recvmsg(4096,socket.CMSG_SPACE(4))
            self.assertEqual(result,msg+msg)
            fd=array.array("i",anc[0][2])[0]
            try:
                self.assertEqual(os.pread(fd,6,0),b"buffer")
            finally:
                os.close(fd)

    def test_aggregate_without_stale_or_expired_windows(self):
        with tempfile.TemporaryDirectory() as d:
            path=Path(d)
            (path/"sample.json").write_text(json.dumps({"limits":[
                {"percent":.93,"resetsAt":"2021-01-01T00:00:00+00:00"},
                {"percent":.49,"resetsAt":"2030-04-14T09:01:02.234+00:00"},
                {"percent":.17,"resetsAt":1900000000000}]}))
            (path/"stale.json").write_text('{"limitsStale":true,"limits":[{"percent":1}]}')
            (path/"broken.json").write_text("{")
            self.assertEqual(peak(path,1740000000),49)

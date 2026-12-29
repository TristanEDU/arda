import tempfile
import unittest
import os
from pathlib import Path
from unittest.mock import patch
import desk


class AtTheDesk(unittest.TestCase):
    def setUp(self):
        self.room = {"activeWorkspace":{"id":1}}
        self.key = "org.omarchy.westlands.penabc123"
        self.editor = {"address":"0x88","pid":99,"workspace":{"id":1},"mapped":True,
                       "class":self.key,"initialClass":self.key,"tags":["westlandsdesk123"]}

    @patch("builtins.print")
    def test_only_the_expected_answer_commits(self, output):
        for token,expected,ok in ((b".+.",b"+",True), (b"!",b"!",True),
                                  (b".",b"+",False), (b"",b"+",False),
                                  (b".leave\n+.",b"+",False), (b"!!",b"!",False),
                                  (b"+",b"!",False),(b"!" + b"."*4095,b"!",False)):
            first,second=os.pipe()
            with (os.fdopen(first,"rb") as source,os.fdopen(second,"wb",buffering=0) as writer,
                  patch("desk.sys.stdin",source)):
                writer.write(token)
                writer.close()
                self.assertEqual(desk.book_answer({"arriving":"0x88"},expected,.05),ok,token)
        with patch("desk.select.select",return_value=([],[],[])):
            self.assertFalse(desk.book_answer({},b"+"))
        output.side_effect=BrokenPipeError
        self.assertFalse(desk.book_answer({},b"!"))

    @patch("desk.subprocess.Popen")
    @patch("desk.cancelled_after", return_value=False)
    @patch("desk.snapshot",return_value=([],{"id":1},[{"activeWorkspace":{"id":1}}]))
    def test_page_must_accept_mapping_and_delivery(self, snapshot, canceled, launch):
        for before,after in [(False,False),(True,False),(True,True)]:
            with (tempfile.TemporaryDirectory() as folder,
                  patch("desk.secrets.token_hex",return_value="abc123"),
                  patch("desk.read",side_effect=[[self.editor],{"id":1}]),
                  patch("desk.book_answer",side_effect=[before,after]) as answer):
                session=desk.ReadingDesk(Path(folder)/"slot.json")
                with (patch.object(session,"attach") as move,
                      patch.object(session,"reveal",return_value=True) as reveal,
                      patch.object(session,"withdraw") as undo,
                      patch.object(session,"status",return_value={"open":True,"address":"0x88"})):
                    result=session.start(True,wake=True)
                self.assertEqual(move.call_count,int(before))
                self.assertEqual(undo.call_count,int(before and not after))
                self.assertEqual(result,{"open":True,"address":"0x88"} if before and after else {"cancelled":True})
                self.assertEqual(reveal.call_count,int(before and after))
                self.assertEqual(answer.call_args_list[0].args,({"arriving":"0x88"},b"+"))
                if before:
                    self.assertEqual(answer.call_args_list[1].args,({"delivered":{"open":True,"address":"0x88"}},b"!"))
                self.assertFalse(session.path.exists())

    def test_prompt_frame_is_not_the_return_layout(self):
        display=dict(id=0,x=0,y=0,width=1920,height=1080,scale=1.25,activeWorkspace={"id":1})
        rect=desk.bounds(display)
        for launched, pending, wake, shifted, expect in (
            (True, True, False, False, False),  # folder and document launch
            (True, True, True, False, False),   # direct launch with ack
            (True, False, False, False, True),  # deliberately floating app
            (True, True, False, True, True),    # moved during staging
            (False, True, False, False, True),  # unrelated window with a stale tag
        ):
            window=self.editor | dict(monitor=0, fullscreen=0, floating=True,
                at=[rect[0]+(150 if shifted else 0),rect[1]],size=rect[2:],
                tags=[desk.FOLDING] if pending else [])
            receipt=(self.key,1,99) if launched else None
            with self.subTest(launched=launched,pending=pending,wake=wake,shifted=shifted), tempfile.TemporaryDirectory() as folder:
                session=desk.ReadingDesk(Path(folder)/"slot.json")
                calls=[]
                def apply(steps,verify=False):
                    calls.extend(steps)
                    return [window | dict(tags=[session.slot["tag"]],floating=False,
                                          workspace={"id":session.slot["shelf"]})]
                with (patch("desk.snapshot",return_value=([window],{"id":1},[display])),
                      patch("desk.read",return_value={"id":1}),patch("desk.cancelled_after",return_value=False),
                      patch("desk.adjust",side_effect=apply),patch.object(session,"focus"),
                      patch.object(session,"rested")):
                    session.attach("0x88",receipt,wake=wake)
                self.assertIs(session.slot["floating"], expect)
                self.assertEqual(session.slot["rect"], window["at"]+window["size"])
                self.assertEqual(any("-"+desk.FOLDING in arg for _,arg in calls), launched and pending)

    def test_withdrawing_keeps_a_later_workspace_and_focus(self):
        for client,take_back in ((6,False),(9,None)):
            window=self.editor|{"workspace":{"id":client}}
            with tempfile.TemporaryDirectory() as folder:
                session=desk.ReadingDesk(Path(folder)/"slot.json")
                session.slot={"shelf":6}
                with (patch.object(session,"select",return_value=window),
                      patch.object(session,"restore") as undo,patch.object(session,"forget") as drop):
                    session.withdraw()
                    if take_back is None:
                        undo.assert_not_called()
                        drop.assert_called_once_with(window)
                    else:
                        undo.assert_called_once_with(take_back)
                        drop.assert_not_called()

    def test_focus_waits_for_the_same_origin_and_owner(self):
        for place,at,canceled,ok in [(1,6,False,True),(1,6,True,False),
                                     (4,6,False,False),(1,3,False,False)]:
            with tempfile.TemporaryDirectory() as folder:
                session=desk.ReadingDesk(Path(folder)/"slot.json")
                session.slot={"address":"0x88","pid":99,"tag":"westlandsdesk123","shelf":6}
                windows=[self.editor|{"workspace":{"id":at}}]
                with (patch("desk.snapshot",return_value=(windows,{"id":place},[])),
                      patch("desk.cancelled_after",return_value=canceled),
                      patch.object(session,"focus") as focus):
                    self.assertEqual(session.reveal(1),ok)
                    self.assertEqual(focus.call_count,int(ok))

    def test_motion_only_on_the_newly_marked_original(self):
        with tempfile.TemporaryDirectory() as folder:
            session=desk.ReadingDesk(Path(folder)/"slot.json")
            session.slot={"address":"0x88","pid":99,"tag":"westlandsdesk123","shelf":6}
            marked=self.editor|{"tags":["westlandsdesk123",desk.ARRIVING]}
            with patch.object(session,"request") as change:
                session.release_motion(marked)
                session.slot["arrival"]=True
                for w in (None,self.editor,marked|{"pid":100},marked|{"address":"0x89"},
                          marked|{"tags":[desk.ARRIVING]}):
                    session.release_motion(w)
                change.assert_not_called()
                session.release_motion(marked)
                change.assert_called_once_with("tag",'tag = "-westlandsarriving"')
                change.reset_mock()
                session.forget(marked)
                self.assertEqual([args.args[1] for args in change.call_args_list],
                                 ['tag = "-westlandsarriving"','tag = "-westlandsdesk123"'])

    def test_a_map_wakes_without_selecting_a_client(self):
        first,second=os.pipe()
        with os.fdopen(first,"rb") as source, os.fdopen(second,"wb",buffering=0) as pipe:
            self.assertFalse(desk.cancelled_after(0,True,source))
            pipe.write(b"...")
            self.assertFalse(desk.cancelled_after(.01,True,source))
            pipe.write(b".leave\n.")
            self.assertTrue(desk.cancelled_after(.01,True,source))
            pipe.close()
            self.assertTrue(desk.cancelled_after(.01,True,source))

    @patch("desk.read", return_value={"id":1})
    @patch("desk.snapshot")
    @patch("desk.atomic", side_effect=RuntimeError("Reached the verified placement"))
    def test_late_mapping_before_placement(self, atomic, snapshot, read):
        client = self.editor | {"monitor":0,"fullscreen":0,"floating":False,
                                "at":[0,0],"size":[700,400]}
        monitor = self.room | {"id":0,"width":1920,"height":1080,"scale":1,"x":0,"y":0}
        snapshot.return_value = ([client],{"id":1},[monitor])
        first,second=os.pipe()
        with (os.fdopen(first,"rb") as source, os.fdopen(second,"wb",buffering=0) as pipe,
              tempfile.TemporaryDirectory() as folder, patch("desk.sys.stdin", source)):
            for data,stop in ((b"..leave\n.", desk.DeskError),(b".", RuntimeError)):
                session=desk.ReadingDesk(Path(folder)/"slot.json")
                pipe.write(data)
                with self.assertRaises(stop):
                    session.attach(client["address"],(self.key,1,99),wake=True)
            atomic.assert_called_once()

    def test_unrelated_archive_request_is_not_consumed(self):
        first,second=os.pipe()
        with os.fdopen(first,"rb") as source, os.fdopen(second,"wb",buffering=0) as pipe:
            pipe.write(b"reader")
            self.assertTrue(desk.cancelled_after(.01,False,source))
            self.assertEqual(source.read(6), b"reader")

    @patch("builtins.print")
    @patch("desk.session")
    def test_page_holds_no_lock_and_rereads_the_desk(self, sessions, output):
        from contextlib import contextmanager
        from unittest.mock import Mock
        locked=[]
        current=Mock()
        current.status.return_value={"open":False}
        after=Mock()
        after.run.return_value={"open":True}
        sequence=iter((current,after))

        @contextmanager
        def session():
            locked.append(True)
            try:
                yield next(sequence)
            finally:
                locked.pop()
        sessions.side_effect=session

        def respond(fd, length):
            self.assertFalse(locked)
            self.assertEqual(length,1)
            return b"w"
        with patch("desk.os.read", side_effect=respond),patch("desk.sys.stdin"):
            self.assertTrue(desk.prepare_page()["open"])
        current.run.assert_not_called()
        after.run.assert_called_once_with("write","",desk.first_frame)
        self.assertFalse(locked)

    @patch("builtins.print")
    @patch("desk.session")
    def test_page_ignores_close_eof_and_unknown_commands(self, sessions, output):
        current=sessions.return_value.__enter__.return_value
        current.status.return_value={"open":False}
        for first in (b"",b"l",b".",b"z"):
            with patch("desk.os.read",return_value=first),patch("desk.sys.stdin"):
                self.assertIsNone(desk.prepare_page())
        current.status.return_value={"open":True}
        with patch("desk.os.read") as reader:
            self.assertTrue(desk.prepare_page()["open"])
            reader.assert_not_called()
        current.run.assert_not_called()

    def test_no_title_or_focus_fallback(self):
        for changed in ({"class":"other"},{"initialClass":"other"},{"mapped":False},
                        {"workspace":{"id":4}},{"hidden":True}):
            intruder = self.editor | changed
            self.assertIsNone(desk.own_window([intruder], self.key, 1))
            self.assertIs(self.editor, desk.own_window([intruder, self.editor], self.key, 1))
        self.assertIsNone(desk.own_window([self.editor, self.editor.copy()], self.key, 1))

    def test_original_requires_all_three_identifiers(self):
        slot = {"pid":99,"address":"0x88","tag":"westlandsdesk123"}
        self.assertTrue(desk.linked(slot, self.editor))
        for changed in ({"pid":100},{"address":"0x89"},{"tags":[]}):
            self.assertFalse(desk.linked(slot, self.editor | changed))

    def test_leave_existing_workspaces_untouched(self):
        used = [{"workspace":{"id":n}} for n in (1,3,6,7)]
        self.assertEqual(desk.free_place(used, [self.room, {"activeWorkspace":{"id":5}}]), 4)
        with self.assertRaises(desk.DeskError):
            desk.free_place([{"workspace":{"id":n}} for n in range(2,11)], [self.room])

    @patch("desk.select.select", return_value=([object()],[],[]))
    @patch("desk.subprocess.Popen")
    @patch("desk.snapshot", return_value=([],{"id":1},[{"activeWorkspace":{"id":1}}]))
    def test_cancel_before_launch(self, reading, launch, listening):
        with tempfile.TemporaryDirectory() as directory:
            session = desk.ReadingDesk(Path(directory)/"slot.json")
            self.assertEqual(session.start(True), {"cancelled":True})
            launch.assert_not_called()

    @patch("desk.select.select", side_effect=[([],[],[]),([object()],[],[])])
    @patch("desk.subprocess.Popen")
    @patch("desk.snapshot", return_value=([],{"id":1},[{"activeWorkspace":{"id":1}}]))
    def test_cancel_after_launch(self, reading, launch, listening):
        with tempfile.TemporaryDirectory() as directory:
            session = desk.ReadingDesk(Path(directory)/"slot.json")
            self.assertEqual(session.start(False), {"cancelled":True})
            self.assertFalse(session.path.exists())
            launch.assert_called_once()
            self.assertEqual(len(launch.call_args.args[0]), 3)

    @patch("desk.adjust")
    def test_drawer_requires_the_stand_and_the_same_surface(self, change):
        m = {"id":0,"width":1536,"height":864,"scale":1.25,"x":0,"y":0,
             "activeWorkspace":{"id":6}}
        source = self.editor | {"monitor":0,"fullscreen":0,"grouped":[],"floating":False,
                                "at":[5,8],"size":[920,528]}
        other = source | {"workspace":{"id":6},"address":"0x77"}
        with tempfile.TemporaryDirectory() as directory:
            session = desk.ReadingDesk(Path(directory)/"slot.json")
            for ready,extra in ((False,[]),(True,[[],{"id":6}]),
                                (True,[[source|{"pid":101}],{"id":6}]),
                                (True,[[source|{"at":[9,9]}],{"id":6}]),
                                (True,[[source],{"id":2}]),(True,[[source,other],{"id":6}]),
                                (True,[[source],{"id":6},[m|{"scale":1}]])):
                replies = [([source],{"id":6},[m])]
                if extra:replies.append((extra[0],extra[1],extra[2] if len(extra)>2 else [m]))
                frames = []
                with patch("desk.stand_ready",return_value=ready), patch("desk.snapshot",side_effect=replies):
                    with self.assertRaises(desk.DeskError):
                        session.run("mount",source["address"],frames.append)
                self.assertEqual(frames,[desk.fits(desk.bounds(m),m)])
                self.assertFalse(session.path.exists())
            change.assert_not_called()

    @patch("desk.select.select")
    def test_no_reply_is_not_a_ready_signal(self, poll):
        import io
        for ready,line,expected in ((True,"place\n",True),(True,"",False),
                                    (True,"cancel\n",False),(False,"place\n",False)):
            poll.return_value=([object()] if ready else [],[],[])
            with patch("desk.sys.stdin",io.StringIO(line)):
                self.assertEqual(desk.stand_ready(),expected)

    @patch.dict("os.environ",XDG_RUNTIME_DIR="/test/session",HYPRLAND_INSTANCE_SIGNATURE="private")
    @patch("desk.socket.socket")
    def test_local_requests(self, create):
        channel = create.return_value.__enter__.return_value
        channel.recv.side_effect = [b'[{"id":',b'4}]',b'']
        self.assertEqual(desk.read("clients"),[{"id":4}])
        channel.connect.assert_called_once_with("/test/session/hypr/private/.socket.sock")
        channel.sendall.assert_called_once_with(b"j/clients")
        create.return_value.__exit__.assert_called_once()
        channel.recv.side_effect = [b'ok',b'']
        desk.change("focus",'workspace = "3"')
        channel.sendall.assert_called_with(b'/dispatch hl.dsp.focus({ workspace = "3" })')

    @patch.dict("os.environ",XDG_RUNTIME_DIR="/test/session",HYPRLAND_INSTANCE_SIGNATURE="private")
    @patch("desk.socket.socket")
    def test_incomplete_reply_does_not_retry_a_move(self, create):
        channel = create.return_value.__enter__.return_value
        for bad in ([b""],[b"o",TimeoutError()],[b"error",b""]):
            channel.reset_mock()
            channel.recv.side_effect=bad
            with self.assertRaises(desk.DeskError):
                desk.change("window.move",'workspace = "2"')
            channel.sendall.assert_called_once()

    @patch("desk.ctl")
    def test_tag_and_check_in_the_same_request(self, invoke):
        invoke.return_value = 'ok\n\n\n[{"pid":32}]'
        self.assertEqual(desk.adjust([("window.tag",'tag = "+test"')],True),[{"pid":32}])
        invoke.assert_called_once_with('[[BATCH]]/dispatch hl.dsp.window.tag({ tag = "+test" });j/clients')
        for reply in ("ok","failed\n\n\n[]","ok\n\n\nok\n\n\n[]"):
            invoke.reset_mock()
            invoke.return_value=reply
            with self.assertRaises(desk.DeskError):
                desk.adjust([("window.tag",'tag = "+test"')],True)
            invoke.assert_called_once()
        invoke.reset_mock()
        with self.assertRaises(desk.DeskError):
            desk.adjust([("focus",";")])
        invoke.assert_not_called()


class FacingPages(unittest.TestCase):
    def setUp(self):
        root=tempfile.TemporaryDirectory()
        self.addCleanup(root.cleanup)
        self.path=Path(root.name)/"reading.json"
        self.desk=desk.ReadingDesk(self.path)
        self.display=dict(id=2,x=-1536,y=52,width=1920,height=1080,scale=1.25,reserved=[0,0,0,33])
        self.main=dict(address="0xa",pid=201,monitor=2,workspace={"id":1},mapped=True,
                       floating=False,fullscreen=0,at=[-1520,60],size=[1400,800],title="A private note")
        self.second=dict(self.main,address="0xb",pid=709,workspace={"id":3},floating=True)
        self.a,self.b=desk.spread(self.display)
        self.left=self.seat(self.main,self.a)
        self.right=self.seat(self.second,self.b)
        self.main_record=self.record(self.main,self.left,self.a)
        self.other_record=self.record(self.second,self.right,self.b)
        self.desk.record(self.main_record | dict(mate=self.other_record))

    def seat(self, client, box):
        return dict(client,at=box[:2],size=box[2:],floating=False,workspace={"id":6})

    def record(self, client, placed, rect):
        info=desk.ticket(client,6,desk.fits(rect,self.display))
        placed["tags"]=[info["tag"]]
        return info

    def state(self,*windows):
        with (patch("desk.read", side_effect=[windows,[self.display]]),
              patch("desk.change") as change, patch("desk.adjust") as adjust):
            s=self.desk.status()
            change.assert_not_called()
            adjust.assert_not_called()
        return s

    def test_layout_scales_with_panel_and_side_margins(self):
        for shape in [self.display,self.display|dict(transform=3,width=1950,height=2460),
                      self.display|dict(scale=1,width=3440,height=1440,reserved=[31,62,39,0])]:
            a,b=desk.spread(shape)
            x,y,w,h=desk.geometry(shape)
            l,t,r,d=shape["reserved"]
            self.assertGreaterEqual(a[0],x+l)
            self.assertGreaterEqual(a[1],y+t)
            self.assertLessEqual(b[0]+b[2],x+w-r)
            self.assertLessEqual(b[1]+b[3],y+h-d)
            self.assertLess(abs(a[0]+b[0]+b[2]-(x*2+l+w-r)),2)
            self.assertEqual(a[1:],b[1:])
            self.assertGreater(b[0]-a[0]-a[2],13)
        for small in [dict(width=1024),dict(height=720),dict(transform=1)]:
            with self.assertRaises(desk.DeskError):
                desk.spread(self.display|small)

    def test_wood_can_arrive_before_two_clients_without_offering_input(self):
        expected=desk.upcoming(self.display)
        actual=self.state(self.left,self.right)
        self.assertEqual(expected,actual["box"]+[actual["gap"]])
        self.assertEqual(desk.upcoming(self.display|dict(width=1140)),[])
        self.desk.record(self.main_record)
        main=self.seat(self.left,desk.bounds(self.display))
        single=self.state(main,self.second)
        self.assertEqual(single["upcoming"],expected)
        self.assertEqual(single["box"],desk.fits(desk.bounds(self.display),self.display))
        self.assertNotIn("beside",single)
        self.assertNotIn("upcoming",self.state(main|dict(fullscreen=2)))

    def test_single_record_has_no_titles_and_survives_shell_reload(self):
        self.assertNotIn("private",self.path.read_text())
        self.desk=desk.ReadingDesk(self.path)
        result=self.state(self.right,self.left)
        self.assertEqual(result["beside"],"0xb")
        self.assertEqual(result["rightOrigin"],3)
        self.assertEqual(result["here"],6)
        self.assertTrue(result["box"])
        self.assertGreater(result["gap"],100)
        with patch("desk.read",return_value=[dict(self.left,focusHistoryID=2),dict(self.right,focusHistoryID=1)]):
            self.assertEqual(self.desk.reading()[1]["pid"],709)
        with patch("desk.read",return_value=[dict(self.left,fullscreen=2),dict(self.right,focusHistoryID=0)]):
            self.assertEqual(self.desk.reading()[1]["pid"],201)

    def test_legacy_desk_recovers_its_own_window_after_rollback(self):
        folder=self.path.parent
        self.path.unlink()
        self.assertEqual(desk.tickets(folder).path.name,"stand.json")
        legacy=dict(self.main_record,tiles=False)
        desk.atomic(self.path,legacy)
        with patch("desk.read",return_value=[self.left]):
            self.assertEqual(desk.tickets(folder).slot,legacy)
        other=folder/"stand.json"
        desk.atomic(other,self.other_record)
        with patch("desk.read",return_value=[self.left,self.right]):
            self.assertEqual(desk.tickets(folder).slot,self.other_record)
            self.assertEqual(desk.ReadingDesk(self.path).slot,legacy)
        with patch("desk.read",return_value=[self.left]):
            self.assertEqual(desk.tickets(folder).slot,legacy)
        self.assertFalse(other.exists())
        with patch("desk.read",return_value=[]):
            self.assertEqual(desk.tickets(folder).path.name,"stand.json")
        self.assertFalse(self.path.exists())

    def test_stale_active_page_cannot_lose_its_companion_from_the_archives(self):
        for call in [lambda d:d.start(True),lambda d:d.run("attach","0xd")]:
            self.desk.record(self.main_record | dict(mate=self.other_record))
            with patch("desk.read",return_value=[self.right]), patch("desk.subprocess.Popen") as launch:
                with self.assertRaises(desk.DeskError):
                    call(self.desk)
                launch.assert_not_called()
            self.assertEqual(desk.ReadingDesk(self.path).slot,self.other_record)

    def test_follow_native_split_without_repositioning_either_client(self):
        self.assertEqual(self.state(self.right,self.left)["spine"],0)
        for dx in (-132,171):
            a=self.a.copy()
            b=self.b.copy()
            a[2]+=dx
            b[0]+=dx
            b[2]-=dx
            left,right=self.seat(self.left,a),self.seat(self.right,b)
            s=self.state(left,right)
            self.assertTrue(s["box"])
            self.assertFalse(s["reversed"])
            self.assertEqual(s["spine"],round(10000*dx/1536))
            swapped=self.state(self.seat(self.right,a),self.seat(self.left,b))
            self.assertTrue(swapped["reversed"])
            self.assertEqual(s["spine"],swapped["spine"])
            self.assertFalse(self.state(left,self.right)["box"])

    def test_manual_travel_is_preserved_until_the_exact_destination_is_accepted(self):
        stand=desk.bounds(self.display)
        for first in (True,False):
            self.desk.record(self.main_record|dict(mate=self.other_record))
            local=self.left if first else self.right
            moved=self.right if first else self.left
            here=self.seat(local,stand)
            away=dict(moved,workspace={"id":8},fullscreen=2)
            state=self.state(away,here)
            self.assertTrue(state["box"])
            self.assertFalse(state["full"])
            self.assertEqual(state["settlement"],8)
            self.assertEqual(state["here"],6)
            with (patch("desk.read",return_value=[here,away]),patch("desk.change") as change,
                  patch("desk.adjust") as adjust):
                self.assertEqual(self.desk.reading()[1],here)
                with self.assertRaises(desk.DeskError):
                    self.desk.release_page("")
                with self.assertRaises(desk.DeskError):
                    self.desk.release_page(state["away"][:-1]+"9")
                change.assert_not_called()
                self.desk.release_page(state["away"])
                change.assert_called_once_with("window.tag",'tag = "-%s"' % moved["tags"][0]+desk.selector_for(moved["address"]))
                adjust.assert_not_called()
            self.assertEqual(self.desk.slot,self.main_record if first else self.other_record)

    def test_do_not_frame_a_manual_move_or_misaligned_edge(self):
        for f in [dict(workspace={"id":4}),dict(monitor=9),dict(pinned=True),dict(grouped=["0x8"]),
                  dict(floating=True),dict(fullscreen=2),dict(at=[self.b[0],self.b[1]+3]),
                  dict(size=[self.b[2]+8,self.b[3]])]:
            s=self.state(self.left,self.right | f)
            self.assertEqual(s["box"],[])
            self.assertTrue(self.desk.paired)

    def test_tiling_respects_swap_a_third_surface_and_the_single_survivor(self):
        self.assertRegex(self.main_record["tag"],r"^westlandsat6x[0-9a-f]{10}$")
        flipped=self.state(dict(self.left,at=self.b[:2]),dict(self.right,at=self.a[:2]))
        self.assertTrue(flipped["reversed"] and flipped["box"])
        a=desk.bounds(self.display)
        first=dict(self.left,at=a[:2],size=a[2:])
        result=self.state(first)
        self.assertTrue(result["box"])
        self.assertFalse(result["crowded"])
        crowded=self.state(dict(first,size=[744,807]),dict(self.right,tags=[]))
        self.assertTrue(crowded["crowded"])
        self.assertFalse(crowded["box"])
        self.assertFalse(self.state(dict(first,floating=True))["box"])

    def test_lost_id_drops_only_that_page_and_never_moves_the_survivor(self):
        for change in [dict(address="0xc"),dict(pid=909),dict(tags=[])]:
            self.desk.record(self.main_record | dict(mate=self.other_record))
            result=self.state(self.left|change,self.right)
            self.assertFalse(result["box"])
            self.assertEqual(result["address"],"0xb")
            self.assertEqual(result["origin"],3)
            self.assertEqual(self.desk.slot,self.other_record)
        self.desk.record(self.main_record | dict(mate=self.other_record))
        self.assertEqual(self.state(self.left)["address"],"0xa")
        self.assertEqual(self.desk.slot,self.main_record)
        self.assertEqual(self.state(),{"open":False})
        self.assertFalse(self.path.exists())

    @patch("desk.adjust")
    def test_reject_wrong_window_or_monitor_before_marking(self,adjust):
        area=desk.bounds(self.display)
        first=self.seat(self.main,area)
        self.desk.record(self.record(self.main,first,area))
        saved=self.path.read_bytes()
        for data in [dict(pid=322),dict(hidden=True),dict(pinned=True),dict(grouped=["0xe"]),
                     dict(workspace={"id":-99}),dict(monitor=7),dict(mapped=False),dict(fullscreen=3)]:
            with patch("desk.snapshot",return_value=([first,self.second|data],{},[self.display])):
                with self.assertRaises(desk.DeskError):
                    self.desk.run("pair","0xb:709")
        with patch("desk.snapshot",return_value=([first,self.second,self.right|dict(address="0x56")],{},[self.display])):
            with self.assertRaises(desk.DeskError):
                self.desk.pair("0xb",709)
        self.assertEqual(saved,self.path.read_bytes())
        adjust.assert_not_called()

    @patch("desk.change")
    @patch("desk.adjust")
    def test_recheck_both_owners_after_marking(self,adjust,change):
        area=desk.bounds(self.display)
        first=self.seat(self.main,area)
        self.desk.record(self.record(self.main,first,area))
        saved=self.path.read_bytes()
        def changed(steps,verify):
            self.assertEqual([s[0] for s in steps],["window.tag"])
            self.assertTrue(verify)
            tag=self.desk.slot["mate"]["tag"]
            return [dict(first,pid=99),dict(self.second,tags=[tag])]
        adjust.side_effect=changed
        with patch("desk.snapshot",return_value=([first,self.second],{},[self.display])):
            with self.assertRaisesRegex(desk.DeskError,"changed"):
                self.desk.pair("0xb",709)
        self.assertEqual(saved,self.path.read_bytes())
        self.assertEqual(adjust.call_count,1)
        self.assertEqual(change.call_count,1)
        self.assertEqual(change.call_args.args[0],"window.tag")

    def test_return_follows_the_verified_tile_in_one_move(self):
        for identity,where,history in ((201,1,0),(201,1,1),(202,1,1),(201,6,0)):
            self.desk.record(self.main_record)
            moved=dict(self.left,workspace={"id":where},pid=identity,focusHistoryID=history)
            with (self.subTest(pid=identity,town=where,focus=history),
                  patch("desk.read",return_value=[self.left]),
                  patch("desk.adjust",return_value=[moved]) as move,
                  patch.object(self.desk,"focus") as recover,
                  patch("desk.change") as other):
                if where!=1:
                    with self.assertRaises(desk.DeskError):
                        self.desk.restore()
                    self.assertTrue(self.path.exists())
                else:
                    self.desk.restore()
                    self.assertFalse(self.path.exists())
                s=desk.selector_for("0xa")
                move.assert_called_once_with([
                    ("window.tag",'tag = "+westlandsreturn1"'+s),
                    ("window.move",'workspace = "1", follow = true'+s),
                    ("window.tag",'tag = "-westlandsreturn1"'+s)],verify=True)
                if where==1 and identity==201:
                    self.assertEqual(recover.call_count,int(history!=0))
                    self.assertEqual(other.call_count,1)
                    self.assertEqual(other.call_args.args[0],"window.tag")
                else:
                    recover.assert_not_called()
                    other.assert_not_called()

    @patch("desk.session")
    def test_approach_holds_nothing_and_cannot_release_other_work(self, session):
        def use(address,command):
            with tempfile.TemporaryFile() as source:
                source.write(command)
                source.seek(0)
                return desk.release_clasp(address,source)
        for cmd in (b"",b"leave",b"!",b".",b"s"):
            self.assertIsNone(use("0xa",cmd))
        self.assertIsNone(use("unexpected",b"u"))
        session.assert_not_called()
        session.return_value.__enter__.return_value=self.desk
        with patch.object(self.desk,"run") as release:
            with self.assertRaises(desk.DeskError):
                use("0xa",b"u")
            self.desk.record(self.main_record)
            with self.assertRaises(desk.DeskError):
                use("0xb",b"u")
            release.assert_not_called()
            use("0xa",b"u")
            release.assert_called_once_with("restore","")

    def test_background_release_does_not_follow_a_tile(self):
        self.desk.record(self.main_record)
        latest=dict(self.left,workspace={"id":1})
        with (patch("desk.read",side_effect=[[self.left],[latest]]),
              patch("desk.adjust") as move,patch("desk.change") as change):
            self.desk.restore(False)
            move.assert_not_called()
            self.assertIn("follow = false",change.call_args_list[0].args[1])

    def test_interrupted_return_keeps_remaining_identity(self):
        with patch.object(desk.ReadingDesk,"return_one",side_effect=[None,desk.DeskError("stop")]):
            with self.assertRaises(desk.DeskError):
                self.desk.restore()
        self.assertEqual(desk.ReadingDesk(self.path).slot,self.main_record)
        with patch.object(self.desk,"select",return_value=dict(self.left,pinned=True)):
            with self.assertRaises(desk.DeskError):
                self.desk.restore()
        self.assertEqual(desk.ReadingDesk(self.path).slot,self.main_record)

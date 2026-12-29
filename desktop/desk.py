#!/usr/bin/env python3
"""One or two real Hyprland clients on the reading stand. No buffers, titles or input.

Only explicit actions move windows. A marker on the surface and the PID both
have to match the session record before returning it to its prior workspace.
"""
from contextlib import contextmanager
from pathlib import Path
import fcntl
import json
import os
import re
import select
import secrets
import time
import subprocess
import socket
import sys
import tempfile

ADDRESS = re.compile(r"0x[0-9a-f]{1,16}")
ARRIVING = "westlandsarriving"
FOLDING = "westlandsfolding"
SHELF = [6, 3, 7, 5, 4, 8, 2, 9, 1, 10]


class DeskError(Exception):
    pass


def cancelled_after(seconds, wake=False, source=None):
    """The book sends a dot on each map and 'leave' on cancellation.

    A dot only ends the wait. It never identifies or authorizes a window.
    The Archives share stdin with their own protocol, so leave their input
    unread. The polling deadline still works if a map is missed.
    """
    source = sys.stdin if source is None else source
    if not select.select([source], [], [], seconds)[0]:
        return False
    if not wake:
        return True
    pending = os.read(source.fileno(), 4096)
    # A late mapping can arrive during the final identity checks. An
    # oversized burst is treated as cancellation, never a hidden 'leave'.
    return not pending or len(pending)==4096 or bool(pending.strip(b"."))


def book_answer(packet, expected, timeout=1.65):
    """Wait for the current page. Dots only announce compositor events."""
    try:
        print(json.dumps(packet,separators=(",",":")),flush=True)
    except BrokenPipeError:
        return False
    limit = time.monotonic()+timeout
    while True:
        remain = limit-time.monotonic()
        if remain<=0 or not select.select([sys.stdin], [], [], remain)[0]:
            return False
        data=os.read(sys.stdin.fileno(),4096)
        if not data or len(data)==4096:
            return False
        reply=data.strip(b".")
        if reply:
            return reply==expected


def ctl(request):
    # Request syntax matches hyprctl. Keep the session path, address and all
    # dispatcher arguments local. Never repeat a write after a timeout.
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])/"hypr"/os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    command = request.encode()
    result = bytearray()
    try:
        # The compositor serves one request per connection, synchronously.
        # Compose the entire request before connecting. Close on every path.
        with socket.socket(socket.AF_UNIX,socket.SOCK_STREAM) as channel:
            channel.settimeout(2)
            channel.connect(str(runtime/".socket.sock"))
            channel.sendall(command)
            while block := channel.recv(65536):
                result.extend(block)
    except OSError as exc:
        raise DeskError("Could not reach the compositor") from exc
    if not result:
        raise DeskError("No reply from the compositor")
    return result.decode("utf-8","replace").strip()


def read(key):
    return json.loads(ctl("j/"+key))


def change(name, fields):
    response = ctl("/dispatch hl.dsp." + name + "({ " + fields + " })")
    if response not in ("ok", ""):
        raise DeskError("This version of Hyprland declined the change")


def series(requests):
    # The local compositor answers in order, with a blank separator. All
    # commands below use fixed selectors, validated addresses and numbers.
    if any(";" in s or "\n" in s for s in requests):
        raise DeskError("Invalid placement request")
    replies = ctl("[[BATCH]]"+";".join(requests)).split("\n\n\n")
    if len(replies) != len(requests):
        raise DeskError("Incomplete placement reply")
    return replies


def snapshot():
    return tuple(json.loads(r) for r in series(["j/clients","j/activeworkspace","j/monitors"]))


def adjust(steps, verify=False):
    requests = ["/dispatch hl.dsp."+name+"({ "+fields+" })" for name,fields in steps]
    if verify:
        requests.append("j/clients")
    replies = series(requests)
    if any(r.strip()!="ok" for r in replies[:len(steps)]):
        raise DeskError("Hyprland declined part of the placement")
    if verify:
        return json.loads(replies[-1])


def geometry(m):
    w, h = round(m["width"]/m["scale"]), round(m["height"]/m["scale"])
    if m.get("transform", 0) % 2:
        w,h = h,w
    return m["x"], m["y"], w, h


def bounds(m):
    x, y, w, h = geometry(m)
    l,t,r,b = m.get("reserved", [0]*4)
    w,h = w-l-r, h-t-b
    text_w, text_h = round(min(w*.78, h*1.19)), round(h*.66)
    return [round(x+l+(w-text_w)*.5), round(y+t+h*.104), text_w, text_h]


def spread(monitor):
    """Two full-resolution client areas. Coordinates are Hyprland logical px."""
    x,y,w,h = geometry(monitor)
    l,t,r,b = monitor.get("reserved",[0]*4)
    w,h = w-l-r, h-t-b
    gap = max(24,2*round(h*.0185))
    page = int((min(w*.835,h*1.66)-gap)*.5)
    height = round(h*.683)
    if page < 512 or height < 405:
        raise DeskError("There isn’t room for two windows. Try a larger display.")
    left = round(x+l+(w-2*page-gap)*.5)
    top = round(y+t+h*.095)
    return ([left,top,page,height], [left+page+gap,top,page,height])


def suitable(w):
    return (w and w["workspace"]["id"]>0 and w.get("mapped") and not w.get("hidden")
            and not w.get("pinned") and not w.get("grouped") and w.get("fullscreen") in (0,1,2))


def rect_of(w):
    return w["at"]+w["size"]


def positioned(slot, w, m, tolerance=230):
    if (not m or not w or m["id"] != w["monitor"]
            or w["floating"] != (not slot.get("tiles")) or w.get("fullscreen")
            or w["workspace"]["id"]!=slot["shelf"] or not suitable(w)):
        return []
    view = fits(rect_of(w),m)
    target=fits(bounds(m),m) if slot.get("tiles") else slot["box"]
    if all(abs(a-b)<tolerance for a,b in zip(view,target)):
        return view
    return []


def binding(left,right,m):
    """Only surround a real gap between aligned clients on a single screen."""
    x,y,w,h = rect_of(left)
    a,b,c,d = rect_of(right)
    gap = a-x-w
    if (abs(y-b)>2 or abs(h-d)>2 or gap<14 or gap>h*.105 or min(w,c)<16):
        return [],0
    box = fits([x,y,a+c-x,h],m)
    if max(box[2:])>9100 or min(box[2:])<2410:
        return [],0
    return box, round(10000*gap/geometry(m)[2])


def upcoming(m):
    """The empty surround only. Actual framing and hit tests use live tiles."""
    try:
        left,right=spread(m)
    except DeskError:
        return []
    gap=right[0]-left[0]-left[2]
    row=left[:2]+[left[2]+gap+right[2],left[3]]
    return fits(row,m)+[round(10000*gap/geometry(m)[2])]


def selector_for(address):
    if not ADDRESS.fullmatch(address):
        raise DeskError("Window unavailable")
    return ', window = "address:' + address + '"'


def ticket(w, shelf, box):
    return dict(address=w["address"], pid=w["pid"], shelf=shelf, origin=w["workspace"]["id"],
                floating=w["floating"], full=w["fullscreen"], rect=rect_of(w),
                box=box, tiles=True, tag="westlandsat"+str(shelf)+"x"+secrets.token_hex(5))


def locate(slot, windows):
    if slot:
        return next((w for w in windows if linked(slot,w)), None)


def fits(rect, monitor):
    x, y, w, h = geometry(monitor)
    a, b, c, d = rect
    return [round(10000*v) for v in ((a-x)/w,(b-y)/h,c/w,d/h)]


def atomic(path, data):
    with tempfile.NamedTemporaryFile(mode="w",dir=path.parent,delete=False) as f:
        json.dump(data,f,separators=(",",":"))
    os.replace(f.name,path)


def free_place(windows, monitors):
    taken = {x["workspace"]["id"] for x in windows} | {v["activeWorkspace"]["id"] for v in monitors}
    shelf = next((i for i in SHELF if i not in taken), None)
    if shelf is None:
        raise DeskError("Free one settlement on the map first")
    return shelf


def own_window(windows, key, origin):
    """Match only the new app id. A title, focus change or another terminal is never enough."""
    matches = [w for w in windows if w.get("class")==key and w.get("initialClass")==key
               and w.get("mapped") and not w.get("hidden") and w["workspace"]["id"]==origin]
    if len(matches) == 1:
        return matches[0]
    return None


def linked(slot, w):
    return (slot["address"] == w["address"] and slot["pid"] == w["pid"]
            and slot["tag"] in w.get("tags", []))


class ReadingDesk:
    def __init__(self, path, slot=None):
        self.path = path
        self.nearby = False
        self.slot = slot or (json.loads(path.read_bytes()) if path.exists() else None)

    def request(self, action, fields):
        change("window." + action, fields + selector_for(self.slot["address"]))

    def select(self, windows=None):
        if not self.slot:
            return None
        return locate(self.slot,read("clients") if windows is None else windows)

    def release_motion(self, w):
        # This mark is never identity or consent. Clear it on delivery or
        # cancellation, only on the very surface we tagged ourselves.
        if (self.slot and self.slot.get("arrival") and w and linked(self.slot,w)
                and ARRIVING in w.get("tags",[])):
            self.request("tag", 'tag = "-%s"' % ARRIVING)

    def focus(self, windows=None):
        w = self.select(windows)
        if not w:
            raise DeskError("This window has closed")
        adjust([("focus", 'workspace = "%d"' % int(w["workspace"]["id"])),
                ("focus", 'window = "address:' + w["address"] + '"')])
        self.release_motion(w)

    def fullscreen(self, mode, on):
        if mode not in (1,2):
            return
        name = "maximized" if mode == 1 else "fullscreen"
        act = "set" if on else "unset"
        self.request("fullscreen", f'mode = "{name}", action = "{act}"')

    def place(self, rect):
        x,y,w,h = map(int, rect)
        self.request("resize", f"x = {w}, y = {h}, relative = false")
        self.request("move", f"x = {x}, y = {y}, relative = false")

    def record(self, main):
        if main:
            atomic(self.path,main)
        else:
            self.path.unlink(missing_ok=True)
        self.slot = main

    def unmark(self, w):
        if w and linked(self.slot,w):
            self.release_motion(w)
            self.request("tag", 'tag = "-%s"' % self.slot["tag"])

    def forget(self, w):
        if self.paired:
            other = self.second()
            other.unmark(other.select())
        self.unmark(w)
        self.record(None)

    @property
    def paired(self):
        return bool(self.slot and self.slot.get("mate"))

    def second(self):
        return ReadingDesk(self.path,self.slot["mate"])

    def members(self, windows):
        """Forget closed surfaces. The survivor keeps its own return ticket.

        Status is strictly observational. In particular, never expand or move
        a survivor in response to a compositor event.
        """
        w = locate(self.slot,windows)
        other = locate(self.slot.get("mate"),windows) if self.paired else None
        if not w:
            if self.slot:
                self.record(self.slot["mate"] if other else None)
            return other,None
        if not other and self.paired:
            self.record({k:v for k,v in self.slot.items() if k!="mate"})
        return w,other

    def apart(self, w, other):
        """A user sent exactly one marked tile away from our workspace.

        Retain both return tickets until they choose a destination. Never
        undo a move from a workspace shortcut merely because we noticed it.
        """
        if not self.paired or not w or not other:
            return
        shelf=self.slot["shelf"]
        first=w["workspace"]["id"]==shelf
        second=other["workspace"]["id"]==shelf
        if first==second:
            return
        if first:
            here,away,staying,leaving=w,other,self,self.second()
        else:
            here,away,staying,leaving=other,w,self.second(),self
        # This is a comparison token only. It is never a dispatcher selector.
        receipt=f'{away["address"]}:{away["pid"]}:{away["workspace"]["id"]}'
        return here,away,staying,leaving,receipt

    def status(self):
        if not self.slot:
            return {"open":False}
        windows = read("clients")
        w,other = self.members(windows)
        if not w:
            return {"open":False}
        split=self.apart(w,other)
        monitor=split[0]["monitor"] if split else w["monitor"]
        m = next((v for v in read("monitors") if v["id"]==monitor), None)
        result = dict(open=True,address=w["address"],here=w["workspace"]["id"],origin=self.slot["origin"],
                      nearby=self.slot.get("nearby") is True, full=bool(w.get("fullscreen")),
                      box=positioned(self.slot,w,m))
        if not other:
            if (self.slot.get("tiles") and m and suitable(w) and not w["floating"]
                    and w["workspace"]["id"]==self.slot["shelf"] and not w["fullscreen"]):
                result["upcoming"]=upcoming(m)
                result["crowded"]=any(v is not w and not v["floating"] and
                    v["workspace"]["id"]==self.slot["shelf"] for v in windows)
            return result
        result.update(beside=other["address"],rightOrigin=self.slot["mate"]["origin"],
                      full=bool(w.get("fullscreen") or other.get("fullscreen")),box=[])
        if split:
            here,away,staying,_,receipt=split
            result.update(here=here["workspace"]["id"],full=bool(here.get("fullscreen")),
                          box=positioned(staying.slot,here,m),
                          away=receipt,settlement=away["workspace"]["id"])
        elif self.slot.get("tiles"):
            result["box"],result["gap"],result["reversed"]=self.spread_at(w,other,m)
            if result["box"]:
                a,b=(other,w) if result["reversed"] else (w,other)
                # Signed offset of the real join from the centre of the stand.
                result["spine"]=round(5000*(a["size"][0]-b["size"][0])/geometry(m)[2])
        elif (positioned(self.slot,w,m,55) and positioned(self.slot["mate"],other,m,55)):
            result["box"],result["gap"] = binding(w,other,m)
        return result

    def spread_at(self,w,other,m):
        empty=[],0,False
        if not m or not other or not self.paired:
            return empty
        for client in (w,other):
            if (not suitable(client) or client.get("floating") or client["monitor"]!=m["id"]
                    or client.get("fullscreen") or client["workspace"]["id"]!=self.slot["shelf"]):
                return empty
        left,right=sorted((w,other),key=lambda v:v["at"][0])
        try:
            a,b=spread(m)
        except DeskError:
            return empty
        # The inner edges belong to Hyprland's splitter. Only constrain
        # the outer silhouette, vertical alignment and width of the gap.
        x,y,width,height=rect_of(left)
        u,v,wide,tall=rect_of(right)
        actual=(x,y,height,v,tall,u+wide,u-x-width)
        target=(a[0],a[1],a[3],b[1],b[3],b[0]+b[2],b[0]-a[0]-a[2])
        if any(abs(i-j)>3 for i,j in zip(actual,target)):
            return empty
        box,gap=binding(left,right,m)
        return box,gap,right is w

    def rested(self,m,placed):
        # A native rule runs on the next compositor event. Observe its
        # response, without replaying the movement or relying on an animation.
        until=time.monotonic()+.275
        while True:
            w=self.select(placed)
            if not suitable(w) or w["workspace"]["id"]!=self.slot["shelf"]:
                return placed
            if self.paired:
                other=self.second().select(placed)
                if not other or self.spread_at(w,other,m)[0]:
                    return placed
            elif positioned(self.slot,w,m,55):
                return placed
            if time.monotonic()>=until:
                return placed
            time.sleep(.008)
            placed=read("clients")

    def reading(self):
        """Expand the active page. While the book has focus use native history."""
        windows=read("clients")
        left,right=self.members(windows)
        if not left:
            raise DeskError("This window has closed")
        split=self.apart(left,right)
        if split:
            return split[2],split[0]
        def priority(w):
            rank=w.get("focusHistoryID",-1)
            return (not w.get("fullscreen"),rank if rank>=0 else len(windows))
        if right and priority(right)<priority(left):
            return self.second(),right
        return self,left

    def return_one(self, focus):
        w = self.select()
        if not w:
            return
        if not suitable(w):
            raise DeskError("Ungroup and unpin the window first, or keep this layout.")
        destination = int(self.slot["origin"])
        if destination < 1:
            raise DeskError("Return using the workspace map")
        # A silent move leaves the empty stand on screen while a separate
        # focus request is in flight. For an ordinary tile, move and follow
        # together. Keep background releases and special geometry separate.
        if (focus and w["workspace"]["id"]!=destination and not w["floating"] and
                not self.slot["floating"] and not w["fullscreen"] and not self.slot["full"]):
            s=selector_for(self.slot["address"])
            step=("window.move",f'workspace = "{destination}", follow = true'+s)
            flag="westlandsreturn"+str(destination)
            if destination<=10 and flag not in w.get("tags",[]):
                steps=[("window.tag",'tag = "+%s"' % flag+s),step,("window.tag",'tag = "-%s"' % flag+s)]
            else:
                steps=[step]
            placed=adjust(steps,verify=True)
            moved=self.select(placed)
            if not moved:
                return
            if moved["workspace"]["id"]!=destination:
                raise DeskError("Could not return the window. Try again.")
            if moved.get("focusHistoryID")!=0:
                self.focus(placed)
            self.unmark(moved)
            return
        self.fullscreen(w.get("fullscreen"),False)
        if w["workspace"]["id"] != destination:
            self.request("move", f'workspace = "{destination}", follow = false')
        if self.slot["floating"]:
            self.request("float", 'action = "on"')
            self.place(self.slot["rect"])
        else:
            self.request("float", 'action = "off"')
        if focus:
            self.focus()
        self.fullscreen(self.slot["full"],True)
        w = self.select()
        if w and w["workspace"]["id"] != destination:
            raise DeskError("Could not return the window. Try again.")
        self.unmark(w)

    def separate(self):
        if not self.paired:
            return
        self.second().return_one(False)
        self.record({k:v for k,v in self.slot.items() if k!="mate"})

    def release_page(self, receipt):
        left,right=self.members(read("clients"))
        if not right:
            raise DeskError("The other window has closed.")
        trip=self.apart(left,right)
        if trip:
            _,away,staying,leaving,current=trip
            if receipt==current:
                leaving.unmark(away)
                self.record({k:v for k,v in staying.slot.items() if k!="mate"})
                return
        elif not receipt:
            self.separate()
            if self.select():
                self.focus()
            return
        raise DeskError("A page moved. Check its settlement and choose again.")

    def restore(self, focus=True):
        self.separate()
        self.return_one(focus)
        self.record(None)

    def pair(self, address, pid):
        windows,_,monitors=snapshot()
        w,other=self.members(windows)
        if not w or other:
            raise DeskError("Start with one window at the desk.")
        m=next((v for v in monitors if v["id"]==w["monitor"]),None)
        if not self.slot.get("tiles"):
            raise DeskError("Put this window back and bring it to the new stand first.")
        if (not m or not suitable(w) or w.get("floating") or w.get("fullscreen")
                or w["workspace"]["id"]!=self.slot["shelf"]):
            raise DeskError("Return to the stand before placing another window.")
        right=next((v for v in windows if v["address"]==address and v["pid"]==pid),None)
        if (not suitable(right) or right is w or pid<=0 or not ADDRESS.fullmatch(address)
                or right["monitor"]!=m["id"]):
            raise DeskError("Choose a different, ungrouped window on this display.")
        shelf=self.slot["shelf"]
        if any(v is not w and v is not right and v["workspace"]["id"]==shelf for v in windows):
            raise DeskError("Another window is on the desk. Move it first.")
        spread(m)  # reject cramped displays before issuing a return ticket
        saved=self.slot
        mate=ticket(right,shelf,fits(bounds(m),m))
        if saved.get("nearby"):
            mate["nearby"]=True
        self.record(saved | dict(mate=mate))
        partner=self.second()
        selector=selector_for(address)
        try:
            tagged=adjust([("window.tag",'tag = "+%s"' % mate["tag"]+selector)],verify=True)
            now=partner.select(tagged)
            current=self.select(tagged)
            keys=("workspace","at","size","mapped","hidden","monitor","floating","pinned","grouped","fullscreen")
            if (not now or not current or any(right.get(k)!=now.get(k) or w.get(k)!=current.get(k) for k in keys)
                    or any(v is not current and v is not now and v["workspace"]["id"]==shelf for v in tagged)):
                partner.unmark(now)
                self.record(saved)
                raise DeskError("The windows changed. Choose again.")
            partner.fullscreen(mate["full"],False)
            steps=[]
            if right["workspace"]["id"]!=shelf:
                # Follow the selected page in the same compositor dispatch. A
                # silent move followed by focus leaves its old side empty for
                # at least one frame on an active reference workspace.
                steps.append(("window.move", f'workspace = "{shelf}", follow = true'+selector))
            if right["floating"]:
                steps.append(("window.float",'action = "off"'+selector))
            placed=adjust(steps,verify=True) if steps else tagged
            a,b=self.select(placed),partner.select(placed)
            if not a or not b or a["workspace"]["id"]!=shelf or b["workspace"]["id"]!=shelf:
                raise DeskError("The workspace changed. Choose again.")
            if b.get("focusHistoryID")!=0:
                partner.focus(placed)
            placed=self.rested(m,placed)
            a,b=self.select(placed),partner.select(placed)
            box,_,flip=self.spread_at(a,b,m)
            if box and flip:
                # Swap only these two verified native neighbours. Their
                # ordinary layout shortcuts still work after placement.
                here=[v for v in placed if v["workspace"]["id"]==shelf]
                if len(here)==2:
                    placed=adjust([("window.swap",'direction = "l"'+selector_for(w["address"]))],verify=True)
                    a,b=self.select(placed),partner.select(placed)
                    box,_,flip=self.spread_at(a,b,m)
            if not box or flip:
                raise DeskError("These windows do not fit side by side.")
        except Exception:
            if self.paired:
                self.separate()
                self.record(saved)
            raise

    def withdraw(self):
        # Only unwind our own pending placement. The user may already have
        # switched to a different settlement or moved the window themselves.
        current=self.select()
        if not current or current["workspace"]["id"]!=self.slot["shelf"]:
            self.forget(current)
            return
        # The writing desk has not taken focus. A canceled launch must
        # never follow the returning window out of a different settlement.
        self.restore(False)

    def reveal(self, origin):
        windows,active,_=snapshot()
        current=self.select(windows)
        if (active["id"]!=origin or not current or current["workspace"]["id"]!=self.slot["shelf"]
                or not current.get("mapped") or current.get("hidden") or cancelled_after(0,True)):
            return False
        self.focus(windows)
        return True

    def shown_status(self):
        # A client is usable even when a different layout is in effect.
        # Never draw over it or return guessed dimensions to the book.
        windows,_,monitors=snapshot()
        w=self.select(windows)
        if w and not any(v is not w and not v.get("floating") and
                         v["workspace"]["id"]==self.slot["shelf"] for v in windows):
            m=next((v for v in monitors if v["id"]==w["monitor"]),None)
            if m:self.rested(m,windows)
        return self.status()

    def occupied(self):
        if not self.slot:
            return False
        # The Archives can open work directly. A close event for the first
        # page may still be on its way even though the second page survives.
        return bool(self.members(read("clients"))[0])

    def start(self, editing, directory=None, document=None, prepare=None, wake=False):
        if self.occupied():
            raise DeskError("Put the current work back to free the desk.")
        windows, active, monitors = snapshot()
        free_place(windows, monitors)
        origin = active["id"]
        if origin < 1:
            raise DeskError("Start from a regular workspace.")
        if prepare:
            monitor = next((m for m in monitors if m["activeWorkspace"]["id"]==origin),None)
            if monitor:
                prepare(fits(bounds(monitor), monitor))
        key = "org.omarchy.westlands." + ("pen" if editing else "fire") + secrets.token_hex(9)
        directory = directory or Path.home()
        command = ["omarchy-launch-terminal","--app-id="+key,"--dir="+str(directory)]
        if editing:
            command.extend(["-e","omarchy-launch-editor","--terminal"])
            if document is not None:
                command.append(str(document))
        # The original launcher keeps the user's terminal, editor, working
        # environment and application scope. It can outlive this helper.
        if cancelled_after(0, wake):
            return {"cancelled":True}
        subprocess.Popen(command, cwd=directory, start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         stdin=subprocess.DEVNULL)
        until = time.monotonic()+5.25
        delay = .036
        while time.monotonic()<until:
            if cancelled_after(delay, wake):
                return {"cancelled":True}
            w = own_window(read("clients"), key, origin)
            if w:
                if read("activeworkspace")["id"]!=origin or cancelled_after(0, wake):
                    return {"cancelled":True}
                if wake and not book_answer({"arriving":w["address"]},b"+"):
                    return {"cancelled":True}
                self.attach(w["address"], (key, origin, w["pid"]), wake=wake)
                if not wake:
                    return self.status()
                # The page can still close while Hyprland applies the batch.
                # Commit only if the page actually received this placement.
                try:
                    state=self.status()
                    if state["open"] and book_answer({"delivered":state},b"!") and self.reveal(origin):
                        return self.shown_status() if self.slot and self.slot.get('tiles') else state
                except Exception:
                    self.withdraw()
                    raise
                self.withdraw()
                return {"cancelled":True}
            delay = min(delay*1.17,.148)
        raise DeskError("No matching window arrived. Select it from the list if it opens.")

    def attach(self, address, launched=None, prepare=None, from_drawer=False, wake=False):
        if self.occupied():
            raise DeskError("Return the work already on the desk first")
        if not ADDRESS.fullmatch(address):
            raise DeskError("Select an open window")
        windows,workspace,monitors = snapshot()
        w = next((v for v in windows if v["address"] == address),None)
        if not suitable(w):
            raise DeskError("Choose an ungrouped window on a regular workspace")
        m = next((v for v in monitors if v["id"] == w["monitor"]),None)
        if not m:
            raise DeskError("Select a window on a connected monitor")
        shelf = free_place(windows, monitors)
        if launched is not None:
            key, origin, pid = launched
            if (own_window(windows,key,origin) is not w or w["pid"]!=pid
                    or read("activeworkspace")["id"]!=origin or cancelled_after(0, wake)):
                raise DeskError("The window changed. Select it to bring it here.")
        placement = bounds(m)
        if from_drawer:
            origin = workspace["id"]
            if origin <= 0 or not prepare:
                raise DeskError("Open the drawer from an empty settlement.")
            prepare(fits(placement,m))
            if not stand_ready():
                raise DeskError("The stand was not ready. Your window stayed in place.")
            windows,workspace,monitors = snapshot()
            current = next((v for v in windows if v["address"] == address), None)
            keys = ("pid","mapped","hidden","monitor","floating","pinned","grouped","fullscreen","workspace","at","size")
            if (not current or any(w.get(k)!=current.get(k) for k in keys)
                    or workspace["id"]!=origin
                    or any(v["workspace"]["id"]==origin for v in windows if v.get("mapped"))):
                raise DeskError("Your workspace changed. Choose the letter again.")
            active = next((v for v in monitors if v["id"]==w["monitor"]), None)
            if not active or bounds(active)!=placement or geometry(active)!=geometry(m):
                raise DeskError("The display changed. Choose the letter again.")
            shelf = free_place(windows, monitors)
        elif prepare:
            prepare(fits(placement,m))
        self.slot = ticket(w,shelf,fits(placement,m))
        # Both entry points use the theme's temporary frame. Only the Council
        # waits for a separate delivery acknowledgement. A user move or resize
        # while waiting supersedes the frame just as it does in hyprland.lua.
        folding = bool(launched and FOLDING in w.get("tags",[]))
        if self.nearby:
            self.slot["nearby"]=True
        if folding and all(abs(a-b)<=2 for a,b in zip(rect_of(w),placement)):
            self.slot["floating"]=False
        if launched and wake and ARRIVING not in w.get("tags",[]):
            self.slot["arrival"]=True
        atomic(self.path,self.slot)
        try:
            selector = selector_for(address)
            marks=[("window.tag",'tag = "+%s"' % self.slot["tag"] + selector)]
            if self.slot.get("arrival"):
                marks.append(("window.tag",'tag = "+%s"' % ARRIVING + selector))
            if folding:
                marks.append(("window.tag",'tag = "-%s"' % FOLDING + selector))
            tagged=adjust(marks, verify=True)
            if not self.select(tagged):
                raise DeskError("Could not mark this window for return")
            self.fullscreen(self.slot["full"],False)
            steps=[("window.move", f'workspace = "{shelf}", follow = false'+selector)]
            if w["floating"]:
                steps.append(("window.float",'action = "off"'+selector))
            placed=adjust(steps,verify=True)
            w=self.select(placed)
            # An unexposed workspace doesn't have its final margins yet.
            # Check the identity here and the first actual tile on reveal.
            if not suitable(w) or w["floating"] or w["workspace"]["id"]!=shelf:
                raise DeskError("The window declined placement")
            # A newly launched window waits offscreen until the open page
            # acknowledges delivery. Existing windows use their own consent.
            if not wake:
                self.focus(placed)
                self.rested(m,placed)
        except Exception:
            self.restore(False)
            raise

    def run(self, action, address, prepare=None):
        if action in ("write","shell"):
            return self.start(action=="write",prepare=prepare,wake=True)
        if action in ("attach","mount"):
            self.attach(address.lower(), prepare=prepare, from_drawer=action=="mount")
        elif action == "restore":
            self.restore()
        elif action == "pair":
            target,_,pid = address.partition(":")
            if not pid.isdecimal():
                raise DeskError("Select an open window.")
            self.pair(target.lower(),int(pid))
        elif action == "unpair":
            self.release_page(address)
            return self.shown_status()
        elif action in ("resume","expand"):
            page,w=self.reading()
            page.focus()
            if action == "expand":
                page.fullscreen(w.get("fullscreen") or 2, not w.get("fullscreen"))
        elif action == "forget":
            self.forget(self.select())
        elif action != "status":
            raise DeskError("Unknown desk action")
        return self.status()


def tickets(folder):
    # A pre-tiling release understands a single floating window only.
    # Leave that ticket readable across upgrades. Keep its parser away
    # from the new pair if we roll back with live applications.
    book=ReadingDesk(folder/"stand.json")
    legacy=folder/"reading.json"
    if not legacy.exists() or book.occupied():
        return book
    earlier=ReadingDesk(legacy)
    return earlier if earlier.occupied() else book


@contextmanager
def session():
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])/"hypr"/os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    if not (runtime/".socket.sock").is_socket() or runtime.stat().st_uid!=os.getuid():
        raise DeskError("Hyprland is unavailable")
    folder = runtime/"westlands"
    folder.mkdir(mode=0o700, exist_ok=True)
    if folder.is_symlink() or folder.stat().st_uid!=os.getuid():
        raise DeskError("Invalid session path")
    with (folder/"lock").open("a") as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        yield tickets(folder)


def stand_ready():
    """Require a positive reply before tagging, floating or moving anything."""
    readable,_,_ = select.select([sys.stdin],[],[],1.65)
    return bool(readable) and sys.stdin.readline(12) == "place\n"


def first_frame(rect):
    # Prepare the 3D surround behind the book while the editor starts.
    print(json.dumps({"layout":rect}),flush=True)


def prepare_page():
    # The book already needs one process to check the desk on entry. Once
    # Python is loaded, let that process take one request on this same page.
    # Never hold the session lock, a socket or a snapshot while we wait.
    with session() as desk:
        status = desk.status()
    if status["open"]:
        return status
    print('{"open":false,"waiting":true}', flush=True)
    # A single byte avoids buffering a subsequent leave or map notification.
    # Any other value (including EOF) closes this one-use channel.
    # The capital form keeps the reader at the tool that sent it.
    letter = os.read(sys.stdin.fileno(), 1)
    action = {b"w":"write", b"s":"shell"}.get(letter.lower())
    if action is None:
        return None
    with session() as fresh:
        fresh.nearby = letter in (b"W", b"S")
        return fresh.run(action, "", first_frame)


def release_clasp(address,source):
    # A hover holds only the interpreter and one input byte. It cannot
    # reserve the lock, decide a move or keep a stale snapshot of work.
    if not ADDRESS.fullmatch(address) or os.read(source.fileno(),1)!=b"u":
        return None
    with session() as desk:
        if not desk.slot or desk.paired or desk.slot["address"]!=address:
            raise DeskError("The work on the stand changed. Choose it again.")
        return desk.run("restore","")


def main():
    action = sys.argv[1] if len(sys.argv)>1 else "status"
    if action == "prepare":
        return prepare_page()
    if action == "clasp" and len(sys.argv)==3:
        return release_clasp(sys.argv[2],sys.stdin)
    with session() as desk:
        desk.nearby = action in ("write","shell","attach") and sys.argv[3:]==["--nearby"]
        return desk.run(action,sys.argv[2] if len(sys.argv)>2 else "",first_frame)


if __name__ == "__main__":
    try:
        reply=main()
        if reply is not None:
            print(json.dumps(reply,separators=(",",":")))
    except DeskError as e:
        print(json.dumps(dict(error=str(e))))
    except (ValueError,OSError,KeyError,TypeError,subprocess.SubprocessError):
        print(json.dumps(dict(error="The desk is unavailable. Work remains in Hyprland.")))

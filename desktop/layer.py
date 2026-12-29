#!/usr/bin/env python3
"""Give one Godot 4.4 Wayland surface the bottom desktop role.

The socket pair is private to this child. Buffers, input values, fractional
scaling and GPU synchronization pass through unmodified. The adapter
separates tied relative motion timestamps for this version of Godot. No public display is created.
"""
import array
import os
from pathlib import Path
import selectors
import signal
import socket
import struct
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
LAYER = "zwlr_layer_shell_v1"


# Optional private release template. The ordinary 4.4.1 build still owns
# imports and recovery. Validate the three files again before a new launch.
TEMPLATE = {
    "godot": "dd7d8366d8e759b2e3c664c8d8499a98e94e165f5b5e0ba96b6f0a5d62512d8b",
    "LICENSE.txt": "b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80",
    "COPYRIGHT.txt": "54345b2362747231e34b138b191914b852d44f15443acff17f04a76d86a5c584",
}


def validated(directory):
    import hashlib
    import stat
    try:
        if directory.is_symlink() or not os.access(directory/"godot", os.X_OK):
            return False
        for name, digest in TEMPLATE.items():
            file = directory/name
            meta = file.lstat()
            if not stat.S_ISREG(meta.st_mode) or meta.st_mode & 0o022 or meta.st_size > 80*1024**2:
                return False
            with file.open("rb") as data:
                if hashlib.file_digest(data, "sha256").hexdigest() != digest:
                    return False
        return True
    except OSError:
        return False


def renderer():
    custom = ROOT/"runtime/renderer"
    if not (Path.home()/".local/state/omarchy/westlands/official").exists() and validated(custom):
        return custom/"godot"
    return ROOT/"runtime/godot"


def words(*values):
    return struct.pack(f"={len(values)}I", *values)


def uint(data, at=0):
    return struct.unpack_from("=I", data, at)[0]


def string(value):
    data = value.encode() + b"\0"
    return words(len(data)) + data + bytes(-len(data) % 4)


def packet(obj, op, body=b""):
    return words(obj, ((8 + len(body)) << 16) | op) + body


class Role:
    def __init__(self):
        self.registries = set()
        self.managers = set()
        self.sync_managers = set()
        self.sync_surfaces = set()
        self.viewporters = set()
        self.viewports = set()
        self.geometry = {"scale": words(1)}
        self.applied = self.geometry.copy()
        self.wl_surface = None
        self.seats = set()
        self.relative_managers = set()
        self.motion_times = {}
        self.keyboards = set()
        self.focused = set()
        self.accepted_entry = False
        self.can_wake = False
        self.decorations = set()
        self.placeholders = set()
        self.layer = self.registry = self.surface = self.top = self.decoration = None
        self.scene_marker = None
        self.remapping = False
        self.configured = False
        self.size = (0,0)
        self.raise_scene = False
        self.committed = False
        self.first = True
        self.keys = 2
        self.seat_pending = False
        self.completed = 0
        self.expect()

    def expect(self, token=0):
        """Only a frame request on a fresh buffer of the study can count."""
        self.waiting = token
        self.changed = False
        self.pending = set()
        self.submitted = set()

    def track(self, op, body):
        if op == 1:
            self.changed = bool(uint(body))
        elif op == 3:
            self.pending.add(uint(body))
        elif op == 6:
            if self.changed:
                self.submitted.update(self.pending)
            self.pending.clear()
            self.changed = False

    def keyboard(self, covered, entering=False):
        """Relinquish keyboard input when an app covers the desktop.

        The setting only takes effect on a commit. When the renderer is
        parked with a frame callback pending, there may be no next buffer
        until the mouse moves. Wake that callback on the existing buffer.
        Never split a pending attachment from its GPU fence.
        """
        mode = 0 if covered else (1 if entering else 2)
        if self.keys == mode:
            return b""
        self.keys = mode
        self.accepted_entry = False
        if self.surface is None:
            return b""
        self.seat_pending = not self.can_wake
        request = packet(self.surface, 4, words(self.keys))
        if self.can_wake and self.wl_surface is not None:
            if self.waiting:
                self.track(6, b"")
            request += packet(self.wl_surface, 6)
        return request

    def entered(self):
        # The compositor can send enter AND leave together while the
        # Council is unmapping. End that one-shot request promptly, so
        # normal on-demand focus can settle. Never mistake it for actual
        # ownership when handing input back to a book or native window.
        return bool(self.focused) or (self.accepted_entry and not self.seat_pending)

    def offer(self):
        """The room itself asked for the book while still on demand."""
        return self.keys == 2 and not self.seat_pending and bool(self.focused)

    def released(self):
        """A veiled room waits for both the commit and the last seat."""
        return self.keys == 0 and not self.seat_pending and not self.focused

    def bind(self, reg, obj):
        if not self.layer:
            raise RuntimeError("This compositor does not support layer shell v4")
        return packet(reg, 0, words(self.layer) + string(LAYER) + words(4, obj))

    def record(self, key, body):
        # Keep a real change coupled to its next buffer and any GPU fence.
        # No request can lift a prior block except a child commit.
        self.geometry[key] = bytes(body)
        if self.applied.get(key) != body:
            self.can_wake = False

    def hide(self):
        # Only at a buffer boundary. The empty commit resets all layer
        # properties. No transparent surface keeps a pointer grab.
        if not self.can_wake or not self.surface or not self.wl_surface:
            return b""
        release=self.keyboard(True)
        self.expect()
        self.focused.clear()
        self.accepted_entry=False
        self.can_wake=False
        self.seat_pending=False
        self.configured=False
        self.raise_scene=False
        return (release+packet(self.wl_surface,1,words(0,0,0))
                +packet(self.wl_surface,6))

    def remap(self,marker):
        # layer-shell requires a fresh initial commit and configure
        # before any buffer after an explicit null attachment.
        self.remapping=True
        self.configured=False
        self.scene_marker=marker
        self.keys=0
        return (packet(self.surface,8,words(0))
                +packet(self.surface,0,words(0,0))
                +packet(self.surface,1,words(15))
                +packet(self.surface,2,words(0xffffffff))
                +packet(self.surface,4,words(0))
                +packet(self.wl_surface,6))

    def request(self, obj, op, body):
        if obj == self.wl_surface:
            if self.waiting:
                self.track(op, body)
            if op == 1 and self.scene_marker is not None:
                self.raise_scene = bool(uint(body)) and self.scene_marker.is_file()
            if op == 6:
                self.can_wake = True
                self.seat_pending = False
                self.applied = self.geometry.copy()
                if self.raise_scene:
                    # Change order on this very commit with the new buffer
                    # and its acquire fence. Never reveal the boot surface.
                    self.raise_scene = False
                    self.scene_marker = None
                    self.committed = True
                    return packet(self.surface,8,words(1)) + packet(obj,op,body)
            elif op == 8:
                # Many 125% redraws end with the same integer scale. Until
                # the next buffer, that repeat can safely accompany focus.
                self.record("scale", body)
            elif op != 3:  # A frame request can accompany a wake commit
                self.can_wake = False
        elif obj in self.viewporters and op == 1 and uint(body,4) == self.wl_surface:
            self.viewports.add(uint(body))
        elif obj in self.viewports:
            if op in (1,2):  # set_source and set_destination
                self.record(op, body)
            else:
                self.can_wake = False
                self.geometry = {"scale": self.geometry["scale"]}
                self.viewports.discard(obj)
        elif obj in self.sync_managers and op == 1 and uint(body,4) == self.wl_surface:
            self.sync_surfaces.add(uint(body))
        elif obj in self.sync_surfaces and op != 0:
            self.can_wake = False
        if obj in self.relative_managers and op == 1:
            self.motion_times[uint(body)] = None
        if obj in self.seats and op == 1:  # wl_seat.get_keyboard
            self.keyboards.add(uint(body))
        if obj == 1 and op == 1:
            self.registries.add(uint(body))
        elif obj in self.registries and op == 0:
            name = body[8:7+uint(body,4)].decode()
            new_id = uint(body,-4)
            if name in ("wp_linux_drm_syncobj_manager_v1","zwp_linux_explicit_synchronization_v1"):
                self.sync_managers.add(new_id)
            if name == "wp_viewporter":
                self.viewporters.add(new_id)
            if name == "zwp_relative_pointer_manager_v1":
                self.relative_managers.add(new_id)
            if name == "wl_seat":
                self.seats.add(new_id)
            if name == "xdg_wm_base":
                self.registry = obj
                self.managers.add(new_id)
                return self.bind(obj, new_id)
            if name == "zxdg_decoration_manager_v1":
                self.decorations.add(new_id)
        elif obj in self.managers:
            if op == 0:
                return packet(obj, 1)
            if op != 2 or self.surface:
                raise RuntimeError("Desktop requires a single Godot surface")
            self.wl_surface = uint(body,4)
            self.surface = new = uint(body)
            # Begin below the independent opening. The first restored
            # scene moves up to Bottom, still behind every normal window.
            level = 0 if self.scene_marker is not None else 1
            return (packet(obj, 0, body + words(0, level) + string("westlands-study"))
                    + packet(new, 0, words(0, 0)) + packet(new, 1, words(15))
                    + packet(new, 2, words(0xffffffff)) + packet(new, 4, words(self.keys)))
        elif obj == self.surface:
            if op == 0:
                return packet(obj, 7)
            if op == 1:
                self.top = uint(body)
                # Reserve the client's id with a real, eventless object.
                self.placeholders.add(self.top)
                return self.bind(self.registry, self.top)
            if op == 4:
                return packet(obj, 6, body)
            if op == 3:
                return b""
            raise RuntimeError("Popups must stay inside the viewport")
        elif obj in self.decorations and op == 1:
            self.decoration = uint(body)
            self.placeholders.add(self.decoration)
            return self.bind(self.registry, self.decoration)
        elif obj in self.placeholders:
            return packet(obj, 1) if op == 0 else b""
        return packet(obj, op, body)

    def event(self, obj, op, body):
        if obj in self.motion_times and op == 0 and len(body) == 24:
            # Godot 4.4 treats relative motion time as a change flag. If
            # several reports share a millisecond, even individually framed
            # deltas disappear. Disambiguate ties only on the room's socket.
            # No position, motion delta or unaccelerated value is stored.
            raw = (uint(body) << 32) | uint(body,4)
            prior = self.motion_times[obj]
            sent = raw
            if prior is not None and prior[0] <= raw <= prior[1]:
                sent = (prior[1]+1) & 0xffffffffffffffff
                body = words(sent>>32,sent & 0xffffffff) + body[8:]
            self.motion_times[obj] = (raw,sent)
        if self.waiting:
            if op == 0 and obj in self.submitted:
                self.completed = self.waiting
                self.expect()
            elif obj == 1 and op == 1:
                self.submitted.discard(uint(body))
                self.pending.discard(uint(body))
        # Only the enter/leave for this one surface is relevant. The
        # keyboard stream is unchanged. An enter confirms actual focus.
        if obj in self.keyboards and op in (1,2) and uint(body,4) == self.wl_surface:
            if op == 1:
                self.focused.add(obj)
                if self.keys == 1:
                    self.accepted_entry = True
            else:
                self.focused.discard(obj)
        if obj == 1 and op == 1:
            old = uint(body)
            self.motion_times.pop(old,None)
            for ids in (self.seats, self.keyboards, self.focused, self.relative_managers):
                ids.discard(old)
            for ids in (self.registries,self.managers,self.decorations,self.placeholders,self.sync_managers,self.sync_surfaces,self.viewporters,self.viewports):
                ids.discard(old)
        elif obj in self.registries and op == 0:
            name = body[8:7+uint(body,4)].decode()
            if name == LAYER and uint(body,-4) >= 4:
                self.layer = uint(body)
            if name in ("zxdg_exporter_v1","zxdg_exporter_v2","xdg_activation_v1",
                        "xdg_toplevel_icon_manager_v1","xdg_toplevel_tag_manager_v1"):
                return b""
        elif obj == self.surface:
            if op == 1:
                return packet(self.top, 1)
            serial, width, height = struct.unpack("=III",body)
            self.size=(width,height)
            if self.remapping:
                self.remapping=False
                self.configured=True
            response = b""
            if self.first and self.decoration:
                response += packet(self.decoration,0,words(2))
            self.first = False
            return (response + packet(self.top,0,words(width,height,4,2))
                    + packet(self.surface,0,words(serial)))
        return packet(obj,op,body)


class Stream:
    def __init__(self, translate):
        self.translate = translate
        self.buffer = bytearray()
        self.fds = array.array("i")

    def close(self):
        for fd in self.fds:
            os.close(fd)
        self.fds = array.array("i")

    def relay(self, src, dst):
        data, extra, flags, _ = src.recvmsg(65536,socket.CMSG_SPACE(253*4),socket.MSG_CMSG_CLOEXEC)
        for level, kind, raw in extra:
            if level == socket.SOL_SOCKET and kind == socket.SCM_RIGHTS:
                self.fds.frombytes(raw)
        if flags & socket.MSG_CTRUNC:
            raise RuntimeError("Incomplete descriptor transfer")
        if not data:
            return False
        self.buffer.extend(data)
        output = bytearray()
        while len(self.buffer) >= 8:
            obj, header = struct.unpack_from("=II",self.buffer)
            size = header >> 16
            if size < 8 or size%4:
                raise ValueError("Invalid Wayland frame")
            if len(self.buffer) < size:
                break
            output.extend(self.translate(obj, header & 65535, self.buffer[8:size]))
            del self.buffer[:size]
        if output:
            ancillary = [(socket.SOL_SOCKET,socket.SCM_RIGHTS,self.fds)] if self.fds else []
            sent = dst.sendmsg([output], ancillary)
            self.close()
            if sent < len(output):
                dst.sendall(output[sent:])
        return True


def main(keeper=None,executable=None):
    role = Role()
    if keeper:
        from porter import test_event, protect_child
        from graphics import problem as graphics_problem
        # Godot can open a blocking native dialog before it owns a surface.
        # Fail over to the working still desktop before starting that child.
        # A parked renderer already passed this check on its first launch.
        error = graphics_problem()
        if error:
            keeper.say("WESTLANDS_GRAPHICS_UNAVAILABLE")
            keeper.send(("EERROR: " + error + "\n").encode())
            test_event("graphics-unavailable")
            return 2
        parent=os.getpid()
        outputs=dict(stdout=subprocess.PIPE,stderr=subprocess.PIPE,stdin=subprocess.DEVNULL,
                     preexec_fn=lambda:protect_child(parent))
        say=keeper.say
    else:
        outputs={}
        def test_event(*_):pass
        def say(*args):print(*args,flush=True)
    managed = "--managed" in sys.argv
    # The compositor can map the empty bottom layer seconds before the
    # first frame. The Council grants input only after its first view report.
    if managed:
        role.keyboard(True)
    runtime = tempfile.TemporaryDirectory(prefix="westlands-", dir=os.environ["XDG_RUNTIME_DIR"])
    control = Path(runtime.name) / "command"
    if managed and "--entrance" in sys.argv:
        role.scene_marker = control.with_suffix(".scene")
    client, child = socket.socketpair()
    display = socket.socket(socket.AF_UNIX)
    display.connect(str(Path(os.environ["XDG_RUNTIME_DIR"]) / os.environ["WAYLAND_DISPLAY"]))
    # Drive animation, shader TIME and simulated particles at the same
    # rate for matched picture comparisons. Never use this for timing.
    gallery = "--gallery" in sys.argv and "--test" in sys.argv
    poses = gallery and "--still-time" in sys.argv
    forward = "--ultra" in sys.argv or (gallery and "--clustered" in sys.argv)
    proc = subprocess.Popen([executable or renderer(),"--path",ROOT/"study","--display-driver","wayland",
                             *(["--fixed-fps","30"] if poses else []),
                             "--single-window",*(["--audio-driver","Dummy"] if "--test" in sys.argv or os.environ.get("WESTLANDS_LAB")=="1" else []),*(["--rendering-method","forward_plus"] if forward else []),"--","--desktop",*sys.argv[1:]],
                            env=dict(os.environ,WAYLAND_SOCKET=str(child.fileno()),WESTLANDS_CONTROL=str(control)),pass_fds=(child.fileno(),),**outputs)
    test_event("renderer",proc.pid)
    if keeper:
        from porter import LAB
        if LAB:
            (Path(os.environ["XDG_RUNTIME_DIR"])/"study.test").write_text(f"{os.getpid()} {proc.pid}")
    child.close()
    req, evt = Stream(role.request), Stream(role.event)
    backlog = []
    # Ask for focus only after the user has explicitly entered an empty room.
    # Return the bottom layer to on-demand mode even if the book stops responding.
    view = "covered"
    release_at = None
    check_at = None
    asleep = False
    receipt = None
    invitation = None
    offering = False
    def message(value):
        nonlocal view, release_at, check_at, asleep, receipt, invitation, offering
        if value.startswith("settle-seat "):
            number = value[12:]
            if number.isascii() and number.isdigit() and len(number)<11:
                receipt = number
            return
        if value.startswith("stand-frame "):
            number = value[12:]
            if (view == "uncovered" and not asleep and not deadline and
                    number.isascii() and number.isdigit() and len(number) < 11):
                role.expect(int(number))
            return
        if value.startswith("check-room "):
            number = value[11:]
            if not (number.isascii() and number.isdigit() and len(number)<11):
                return
            invitation = number
            # Let the compositor apply on-demand focus, including any
            # enter/leave already waiting in the display socket. A new
            # view or a deliberate user action cancels this fallback.
            if view == "uncovered" and not asleep and not role.focused and release_at is None:
                check_at = time.monotonic() + .08
            return
        if value == "visit-room":
            # A direct choice on the stand. Make the room eligible for
            # on-demand focus on the way out, without taking it from work.
            if view == "covered" and not asleep and role.surface is not None and not deadline:
                release_at = time.monotonic()+.185
                display.sendall(role.keyboard(False))
            return
        if value == "enter-room":
            check_at = None
            if view == "uncovered" and not asleep and role.surface is not None and not deadline:
                # A buffer waiting for a fence can delay the new role. An
                # arbitrary short pulse can disappear before the next commit.
                # Bound the wait even if the renderer stops. A real buffer
                # change may defer the request until the next child commit.
                release_at = time.monotonic()+(.185 if role.can_wake else .32)
                display.sendall(role.keyboard(False, entering=True))
            return
        if value == "open-book":
            # The request came from this room. Let the exclusive overlay
            # take focus directly from a settled on-demand layer. Dropping
            # the room to None first leaves an interval with no recipient.
            offering = view == "uncovered" and not asleep and role.offer()
            value = "veiled"
        elif value in ("withdraw","covered","veiled","shelf","uncovered","hibernate","awaken","stop"):
            offering = False
        if value in ("withdraw","covered","veiled","shelf","uncovered","hibernate","awaken","stop"):
            if value in ("hibernate","awaken"):
                asleep = value=="hibernate"
            else:
                view = value
            release_at = check_at = None
            if asleep or view != "uncovered":
                role.expect()
                role.completed = 0
            # During startup an earlier focus request can still undo the
            # handoff. Keep the ordered withdrawal in that case.
            request = role.keyboard(not offering and (asleep or view not in ("uncovered","shelf")))
            if request:
                display.sendall(request)
        backlog.append("veiled" if value == "shelf" else value)

    def deliver():
        if not backlog or control.exists():
            return
        pending = control.with_suffix(".tmp")
        pending.write_text("\n".join(backlog))
        backlog.clear()
        pending.replace(control)

    deadline = shelving = arriving = None
    draining=unmapped=False
    drain_file=control.with_suffix(".drain")
    requested=False
    asleep_file=control.with_suffix(".sleep")
    marker=control.with_suffix(".scene")
    def stop(reason="stop"):
        nonlocal deadline, shelving, arriving
        if deadline:return
        test_event("stop",reason)
        # Draining shader jobs during a cold, interrupted start can take
        # longer than destroying an already presented scene. This is a cap.
        deadline=time.monotonic()+(16. if keeper and role.scene_marker else 4.)
        shelving=arriving=None
        if keeper and keeper.sleeping:keeper.wake(sel,proc)
        # The main thread can still be constructing the room with an
        # earlier view command unread. Let it abandon that work unsaved.
        if keeper:control.with_suffix(".cancel").touch()
        message("stop")

    def signal_stop(*_):
        nonlocal requested
        requested=True
    signal.signal(signal.SIGTERM,signal_stop)
    signal.signal(signal.SIGHUP,signal_stop)
    try:
        with selectors.DefaultSelector() as sel:
            sel.register(client,1,(req,display))
            sel.register(display,1,(evt,client))
            if keeper:
                sel.register(keeper.side,1,None)
                sel.register(proc.stdout,1,"out")
                sel.register(proc.stderr,1,"err")
            elif managed:
                sel.register(sys.stdin,1,None)
            buf = b""
            while proc.poll() is None:
                now=time.monotonic()
                if requested or (keeper and keeper.lost):stop("disconnected")
                if keeper and deadline and not draining and drain_file.is_file():
                    # Godot has irrevocably stopped rendering. The buffer
                    # boundary is still mandatory, even on an early quit.
                    draining=True
                    deadline=now+45.
                    test_event("drain")
                if draining and not unmapped and role.can_wake:
                    hide=role.hide()
                    if hide:
                        display.sendall(hide)
                        unmapped=True
                        say("WESTLANDS_UNMAPPED")
                        test_event("unmapped")
                if deadline and now>deadline:
                    test_event("timeout")
                    proc.terminate()
                    break
                if shelving:
                    if now>shelving:stop("shelf-timeout")
                    elif control.with_suffix(".refuse").is_file():stop("not-saved")
                    elif asleep_file.is_file():
                        reject=keeper.reject()
                        if reject:
                            stop(reject)
                            continue
                        hide=role.hide()
                        if hide:
                            display.sendall(hide)
                            marker.unlink(missing_ok=True)
                            asleep_file.unlink(missing_ok=True)
                            shelving=None
                            receipt=check_at=release_at=None
                            buf=b""
                            keeper.park(sel,proc,role.size)
                if keeper and keeper.sleeping:
                    reason=keeper.invalid(role.size)
                    if reason:stop(reason)
                if arriving:
                    if now>arriving:stop("remap-timeout")
                    elif role.configured:
                        test_event("configured")
                        message("reopen")
                        arriving=None
                deliver()
                delay=.015 if shelving or arriving else (.05 if backlog or (deadline and not draining) else .5)
                if release_at is not None:
                    remaining = release_at - time.monotonic()
                    if (role.entered() and view == "uncovered") or remaining <= 0:
                        release_at = None
                        display.sendall(role.keyboard(view != "uncovered"))
                    else:
                        delay = min(delay, remaining)
                if check_at is not None:
                    if role.focused or deadline:
                        check_at = None
                    else:
                        delay = min(delay, max(0, check_at-time.monotonic()))
                # A socket write alone does not release the seat. Wait for
                # a pending surface commit and for the compositor to take
                # focus away from this room. Send only the receipt to the book.
                if offering and not role.focused:
                    offering = False
                    display.sendall(role.keyboard(True))
                leaving = view == "veiled" and not offering and not role.released()
                if receipt and release_at is None and check_at is None and not leaving:
                    say("WESTLANDS_SEATED", receipt)
                    receipt = None
                ready = sel.select(delay)
                # Drain commands before deciding the seat was left empty.
                if not ready and check_at is not None and time.monotonic() >= check_at:
                    check_at = None
                    say("WESTLANDS_INVITE",invitation)
                for key,_ in ready:
                    if key.data=="visitor":
                        reason=keeper.resume(sel,proc,role.size)
                        if reason=="busy":continue
                        if reason:
                            stop(reason)
                            continue
                        view="covered"
                        asleep=False
                        display.sendall(role.remap(marker))
                        arriving=time.monotonic()+2.4
                        continue
                    if key.data in ("out","err"):
                        chunk=os.read(key.fd,8192)
                        if key.data=="out" and b"WESTLANDS_CANCELLED" in chunk:test_event("cancelled")
                        if key.data=="err" and (b"ERROR" in chunk or b"error" in chunk):
                            test_event("diagnostic",chunk[:280].decode(errors="replace").replace("\n"," "))
                        if not chunk:sel.unregister(key.fileobj)
                        elif not keeper.sleeping:keeper.send((b"O" if key.data=="out" else b"E")+chunk)
                        continue
                    if key.data is None:
                        try:data = os.read(key.fd,4096)
                        except ConnectionResetError:data=b""
                        if not data:
                            sel.unregister(key.fileobj)
                            stop("peer-left")
                        else:
                            buf += data
                            while b"\n" in buf:
                                value, buf = buf.split(b"\n",1)
                                if value == b"stop":
                                    stop()
                                elif value==b"shelve" and keeper and not deadline and not shelving:
                                    shelving=time.monotonic()+2.5
                                    test_event("shelving")
                                    message("covered")
                                    message("shelve")
                                elif not deadline and not shelving:
                                    message(value.decode("utf-8","replace"))
                        continue
                    stream, peer = key.data
                    try:
                        if not stream.relay(key.fileobj, peer):
                            if key.fileobj is display:
                                test_event("display-lost")
                                return 1
                            return proc.wait(timeout=3)
                    except (ConnectionResetError, BrokenPipeError):
                        # A renderer killed with unread events can reset
                        # its socket instead of returning EOF. Preserve its
                        # signal for the shell's startup and failure guards.
                        # Never turn a live compositor I/O failure into success.
                        try:
                            code = proc.wait(timeout=.4)
                        except subprocess.TimeoutExpired:
                            code = None
                        if code is None or code >= 0:
                            raise
                        return code
                    if role.committed:
                        role.committed = False
                        say("WESTLANDS_COMMITTED")
                    if role.completed:
                        if view == "uncovered" and not asleep and not deadline:
                            say("WESTLANDS_FRAME",role.completed)
                        role.completed = 0
    finally:
        # Closing the socket before its client has gone trips the Wayland
        # event thread's fatal error branch even during normal destruction.
        if keeper and keeper.sleeping:
            proc.send_signal(signal.SIGCONT)
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=4)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
        test_event("reaped",proc.pid,proc.returncode)
        client.close()
        display.close()
        req.close()
        evt.close()
        runtime.cleanup()
    return proc.returncode


if __name__ == "__main__":
    if sys.argv[1:] == ["--verify-template"]:
        sys.exit(0 if validated(ROOT/"runtime/renderer") else 1)
    if "--managed" in sys.argv and "--entrance" in sys.argv and "--test" not in sys.argv:
        sys.path.insert(0,str(ROOT/"desktop"))
        import porter
        sys.exit(porter.run(ROOT,renderer(),main))
    sys.exit(main())

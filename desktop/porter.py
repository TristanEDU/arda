"""Lifetime of the private compositor bridge.

Quickshell force-kills a Process as soon as its QML owner is destroyed.
The short-lived peer owns no Wayland handles. Its child owns both ends
of the bridge until Godot exits, even on an abrupt IPC disconnect.
Only a silenced, saved and completely unmapped scene may be lent again.
"""
from pathlib import Path
import ctypes
import fcntl
import os
import selectors
import signal
import socket
import struct
import subprocess as sp
import sys
import time
import traceback

TTL = 75.0
MIN_AVAILABLE = 3072 * 1024  # KiB, in addition to the resident room
MAX_PRESSURE = 2.0          # 10-second full memory stall percentage
LAB = (os.getenv("WESTLANDS_LAB")=="1" and Path.home().parent.name.startswith("study-test.")
       and Path(os.environ["XDG_RUNTIME_DIR"]).name.startswith("w."))
CLOCK = lambda: time.clock_gettime(time.CLOCK_BOOTTIME)

def test_event(kind, *detail):
    if LAB:
        with (Path(os.environ["XDG_RUNTIME_DIR"])/"passage.events").open("a") as out:
            print(time.time_ns()//1000000,os.getpid(),kind,*detail,file=out)

def why_evict(root):
    state=Path.home()/".local/state/omarchy/westlands"
    try:
        if (state/"plain").exists() or (state/"no-reuse").exists():return "disabled"
        if (state/"official").exists():return "renderer"
        if root.parent.name=="releases" and (state/"active").resolve(strict=True)!=root:return "release"
        fields=dict(row.split(":",1) for row in Path("/proc/meminfo").read_text().splitlines())
        if int(fields["MemAvailable"].split()[0])<MIN_AVAILABLE:return "memory"
        pressure=Path("/proc/pressure/memory")
        if pressure.exists():
            full=next(line for line in pressure.read_text().splitlines() if line.startswith("full "))
            if float(full.split()[1].split("=")[1])>=MAX_PRESSURE:return "pressure"
        for battery in Path("/sys/class/power_supply").glob("*/status"):
            if battery.read_text().strip()=="Discharging":return "battery"
        if LAB and (state/"evict-test").is_file():return "test"
    except (KeyError,ValueError,OSError,IndexError,StopIteration):return "unavailable"
    return ""

def locked():
    try:
        p=sp.run(["omarchy-shell","lock","isLocked"],capture_output=True,timeout=.45)
        return p.returncode!=0 or p.stdout.strip()!=b"false"
    except (OSError,sp.TimeoutExpired):return True

def profile_version():
    home=Path(os.environ.get("XDG_DATA_HOME") or Path.home()/".local/share")
    try:
        st=(home/"godot/app_userdata/The Wizard's Study/study.cfg").stat()
        return st.st_dev,st.st_ino,st.st_mtime_ns,st.st_size
    except FileNotFoundError:return ()
    except OSError:return None

def peer_ok(sock):
    cred=sock.getsockopt(socket.SOL_SOCKET,socket.SO_PEERCRED,12)
    return struct.unpack("3i",cred)[1]==os.getuid()

def relay(peer):
    """Bounded packet sizes keep the two output streams separate."""
    with peer,selectors.DefaultSelector() as watch:
        watch.register(peer,1)
        watch.register(0,1)
        try:
            while True:
                for key,_ in watch.select():
                    if key.fileobj==0:
                        chunk=os.read(0,4096)
                        if not chunk:
                            watch.unregister(0)
                            peer.shutdown(socket.SHUT_WR)
                        else:peer.send(chunk)
                    else:
                        block=peer.recv(16384)
                        if not block:return 1
                        if block[:1]==b"X":return int(block[1:])
                        if block[:1] in (b"O",b"E"):
                            fd=1 if block[:1]==b"O" else 2
                            buf=memoryview(block)[1:]
                            while buf:buf=buf[os.write(fd,buf):]
        except (BrokenPipeError,ConnectionResetError):return 1

class Keeper:
    def __init__(self,root,side,lock,path,identity):
        self.root=root
        self.side=side
        self.lock=lock
        self.path=path
        self.identity=identity
        self.listener=None
        self.sleeping=False
        self.lost=False
        self.check=0.
        self.deadline=0.
        self.screen=None
        self.saved=profile_version()
        self.side.settimeout(.55)

    def send(self,block):
        if self.side is None or self.lost:return
        try:self.side.send(block)
        except OSError:self.lost=True

    def say(self,*words):
        self.send(b"O"+(" ".join(map(str,words))+"\n").encode())

    def drop(self,sel,code):
        if self.side is not None:
            if sel is not None:
                try:sel.unregister(self.side)
                except KeyError:pass
            self.send(b"X"+str(code).encode())
            self.side.close()
            self.side=None
        self.lost=False

    def vanish(self,sel):
        if self.listener is not None:
            sel.unregister(self.listener)
            self.listener.close()
            self.listener=None
            self.path.unlink(missing_ok=True)

    def reject(self):
        # An independent lock query is required even when the old shell
        # thought the display was clear. No cache on an unknown lock state.
        return why_evict(self.root) or ("locked" if locked() else "")

    def park(self,sel,proc,screen):
        self.path.unlink(missing_ok=True)
        self.listener=socket.socket(socket.AF_UNIX,socket.SOCK_SEQPACKET)
        self.listener.bind(str(self.path))
        self.listener.listen(1)
        sel.register(self.listener,1,"visitor")
        self.screen=screen
        self.saved=profile_version()
        self.check=0
        self.deadline=CLOCK()+TTL
        if LAB:
            self.deadline=CLOCK()+min(TTL,max(1.,float(os.getenv("WESTLANDS_TEST_TTL",TTL))))
        proc.send_signal(signal.SIGSTOP)
        self.sleeping=True
        test_event("parked",proc.pid)
        self.drop(sel,0)

    def invalid(self,screen,urgent=False):
        now=CLOCK()
        if now>=self.deadline:return "expired"
        if screen!=self.screen:return "display"
        if now<self.check and not urgent:return ""
        self.check=now+1.8
        if self.saved is None or profile_version()!=self.saved:return "settings"
        reason=why_evict(self.root)
        if reason:return reason
        if locked():return "locked"
        return ""

    def wake(self,sel,proc):
        self.vanish(sel)
        if self.sleeping:
            proc.send_signal(signal.SIGCONT)
            self.sleeping=False

    def resume(self,sel,proc,screen):
        peer,_=self.listener.accept()
        peer.settimeout(.4)
        try:
            if not peer_ok(peer):
                peer.close()
                return "busy"
            key=peer.recv(4096)
            reject=self.invalid(screen,True) if key==self.identity else "changed"
            if reject:
                peer.send(b"retry")
                peer.close()
                return reject
            peer.send(b"attached")
        except OSError:
            peer.close()
            return "busy"
        self.side=peer
        sel.register(peer,1,None)
        self.wake(sel,proc)
        self.say("WESTLANDS_RETURN")
        test_event("returned",proc.pid)
        return ""

def protect_child(parent):
    # Do not strand a stopped process if the bridge itself is destroyed.
    if ctypes.CDLL(None).prctl(1,signal.SIGKILL,0,0,0)!=0 or os.getppid()!=parent:
        os._exit(1)

def run(root,renderer,main):
    base=Path(os.environ["XDG_RUNTIME_DIR"])
    st=base.stat()
    if st.st_uid!=os.getuid() or st.st_mode&0o077:raise SystemExit("Expected a private runtime directory")
    screen=base/os.environ["WAYLAND_DISPLAY"]
    info=screen.stat()
    prefix=base/f"study-{info.st_dev:x}-{info.st_ino:x}"
    path=prefix.with_suffix(".seat")
    lock=os.open(prefix.with_suffix(".lease"),os.O_CLOEXEC|os.O_NOFOLLOW|os.O_RDWR|os.O_CREAT,0o600)
    ident=b"room1\0"+os.fsencode(root)+b"\0"+os.fsencode(renderer)+b"\0"+b"\0".join(map(os.fsencode,sys.argv[1:]))
    until=time.monotonic()+13.
    while True:
        try:
            fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
            break
        except BlockingIOError:pass
        if time.monotonic()>until:
            print("Previous study is still closing",file=sys.stderr)
            return 1
        s=socket.socket(socket.AF_UNIX,socket.SOCK_SEQPACKET)
        s.settimeout(1.)
        try:
            s.connect(str(path))
            if peer_ok(s):
                s.send(ident)
                if s.recv(40)==b"attached":
                    os.close(lock)
                    s.settimeout(None)
                    return relay(s)
        except OSError:pass
        finally:s.close()
        time.sleep(.04)
    front,side=socket.socketpair(socket.AF_UNIX,socket.SOCK_SEQPACKET)
    pid=os.fork()
    if pid:
        side.close()
        os.close(lock)
        return relay(front)
    front.close()
    os.setsid()
    # Never hold a Quickshell stream or the installer's locks open.
    null=os.open(os.devnull,os.O_RDWR)
    for f in (0,1,2):os.dup2(null,f)
    for s in os.listdir("/proc/self/fd"):
        fd=int(s)
        if fd>2 and fd not in (lock,side.fileno()):
            try:os.close(fd)
            except OSError:pass
    keeper=Keeper(root,side,lock,path,ident)
    result=1
    try:
        result=main(keeper,renderer)
    except BaseException:
        keeper.send(b"E"+traceback.format_exc().encode()[-4096:])
        test_event("bridge-error",sys.exc_info()[0].__name__)
    finally:
        test_event("closed",result)
        path.unlink(missing_ok=True)
        keeper.drop(None,result)
        os.close(lock)
    os._exit(0)

#!/usr/bin/python3 -IB
"""Keep the ordinary Omarchy bar and dock available on every other theme."""

from contextlib import contextmanager
from hashlib import sha256
from pathlib import Path
import fcntl
import json
import os
import stat
import subprocess as sp
import sys
import tempfile
import time

HOME = Path.home()
CONFIG = HOME / ".config/omarchy/shell.json"
STATE = HOME / ".local/state/omarchy"
DESK = STATE / "westlands"
SAVED = DESK / "chrome.json"
BAR = STATE / "toggles/bar-off"
THEME = HOME / ".config/omarchy/themes/lord-of-the-rings"


def ours():
    return (STATE / "current/theme.name").read_text().strip() == THEME.name


@contextmanager
def locked():
    fd = os.open(DESK / "chrome.lock", os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW, 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        os.close(fd)


def safe_text(path):
    info = path.lstat()
    if not (stat.S_ISREG(info.st_mode) and info.st_uid == os.getuid()
            and info.st_nlink == 1 and info.st_size <= 4 * 1024**2):
        raise ValueError(f"Leave nonstandard {path.name} untouched")
    return path.read_text()


def replace(path, text, old=None):
    mode = 0o600 if old is None else stat.S_IMODE(path.stat().st_mode) & 0o777
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False, mode="w") as f:
        temp = Path(f.name)
        f.write(text)
        f.flush()
        os.fchmod(f.fileno(), mode)
        os.fsync(f.fileno())
    try:
        if old is None:
            os.link(temp, path)
        else:
            if safe_text(path) != old:
                raise ValueError(f"{path.name} changed, try again")
            temp.replace(path)
    finally:
        temp.unlink(missing_ok=True)


def toggle(hidden):
    # Omarchy's flag is called bar-off. No plugin is ever unregistered.
    sp.run(["omarchy", "toggle", "bar", "on" if hidden else "off"],
           timeout=6, check=True)


def formatted(data):
    return json.dumps(data, ensure_ascii=False, indent=2) + "\n"


def entering():
    if SAVED.exists() or SAVED.is_symlink():
        return
    before = safe_text(CONFIG) if CONFIG.exists() else None
    after = before
    if before is not None:
        data = json.loads(before)
        if not isinstance(data, dict) or not isinstance(data.get("dock", {}), dict):
            raise ValueError("Unrecognized dock settings")
        dock = data.setdefault("dock", {})
        if dock.get("visibility") != "hidden":
            dock["visibility"] = "hidden"
            after = formatted(data)
    bar = not BAR.exists() and not BAR.is_symlink() and not BAR.parent.is_symlink()
    saved = {"bar": bar, "before": None, "digest": None}
    if before != after:
        saved.update(before=before, digest=sha256(after.encode()).hexdigest())
    # Save before changing either setting, including the absent-dock case.
    replace(SAVED, json.dumps(saved, ensure_ascii=False))
    if before != after:
        replace(CONFIG, after, before)
    if bar:
        toggle(True)


def leaving():
    if not SAVED.exists():
        return
    saved = json.loads(safe_text(SAVED))
    if saved["bar"] and BAR.is_file() and not BAR.is_symlink() and not BAR.parent.is_symlink():
        toggle(False)
    before = saved["before"]
    if before is not None and CONFIG.exists():
        now = safe_text(CONFIG)
        if sha256(now.encode()).hexdigest() == saved["digest"]:
            replace(CONFIG, before, now)
        else:
            # Preserve changes made while working, including new dock settings.
            data = json.loads(now)
            old = json.loads(before)
            dock = data.get("dock")
            if isinstance(dock, dict) and dock.get("visibility") == "hidden":
                if "visibility" in old.get("dock", {}):
                    dock["visibility"] = old["dock"]["visibility"]
                else:
                    del dock["visibility"]
                    if not dock and "dock" not in old:
                        del data["dock"]
                replace(CONFIG, formatted(data), now)
    SAVED.unlink()


def ready():
    until = time.monotonic() + 5
    while time.monotonic() < until and ours() and not (DESK / "plain").exists():
        try:
            call = sp.run(["qs", "ipc", "-p", THEME / "shell.qml", "call", "fellowship", "status"],
                          capture_output=True, timeout=0.65)
            if call.returncode == 0 and call.stdout.strip():
                return True
        except sp.TimeoutExpired:
            pass
        time.sleep(0.12)
    return False


def main():
    launch = ["bash", THEME / "westlands"]
    if not ours():
        try:
            with locked():
                if not ours():
                    leaving()
        finally:
            sp.run(launch, check=True, timeout=90)
        return
    # The normal bar remains usable if the optional desktop failed to start.
    try:
        sp.run(launch, check=True, timeout=15)
        if ready():
            with locked():
                if ours() and not (DESK / "plain").exists():
                    entering()
                    return
    except (OSError, ValueError, sp.SubprocessError):
        with locked():
            leaving()
        raise
    with locked():
        leaving()


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, sp.SubprocessError) as exc:
        sys.exit(f"Arda theme hook — {exc}")

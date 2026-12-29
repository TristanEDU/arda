"""Passive user-reviewed Codex hook. It never reads Codex input or writes output.

The installed command drains stdin to /dev/null before starting this module.
It supplies one fixed event word. The process tree ties it to an open terminal.
An event cannot resolve any permission request, approve work or stop a turn.
"""
import os
import subprocess
import sys
from pathlib import Path


def worker(pid, proc=Path("/proc")):
    for _ in range(5):
        if pid <= 1:
            return
        parent = proc / str(pid)
        if parent.stat().st_uid != os.getuid():
            return
        name = (parent/"comm").read_text().strip()
        if name == "codex":
            return pid
        if name not in {"bash", "sh", "dash", "zsh", "fish", "env"}:
            return
        pid = int((parent/"stat").read_text().rsplit(")", 1)[1].split()[1])


def send(kind):
    if kind not in {"running", "approval", "finished", "unknown"}:
        return
    controller = Path.home()/".config/omarchy/themes/lord-of-the-rings/shell.qml"
    pid = worker(os.getppid())
    if not pid or not controller.is_file():
        return
    subprocess.run(["/usr/bin/qs", "ipc", "-p", str(controller), "call",
                    "fellowship", "signalFor", "codex", kind, str(pid)],
                   stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL, timeout=.5, check=False)


if __name__ == "__main__":
    try:
        send(sys.argv[1])
    except (OSError, ValueError, IndexError, subprocess.SubprocessError):
        pass

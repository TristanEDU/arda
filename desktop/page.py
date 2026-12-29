#!/usr/bin/env python3
"""One explicit change to the display light. Never inspect a client or a page."""
from pathlib import Path
import json
import subprocess
import sys

PAPER=Path.home()/".local/state/omarchy/westlands/active/desktop/page.frag"


def call(*args):
    return subprocess.run(["hyprctl",*args],stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL,text=True,timeout=1.25,check=True).stdout.strip()


def current():
    value=json.loads(call("-j","getoption","decoration:screen_shader"))
    if not isinstance(value,dict) or not isinstance(value.get("str"),str):
        return "unknown"
    if value["str"]==str(PAPER):
        return "warm"
    return "day" if value["str"] in ("", "[[EMPTY]]") else "other"


def apply(request):
    prior=current()
    # Never use a path, script or command received from IPC. The Lua side
    # does a second ownership check in the same dispatch as the change.
    if request=="read" and prior=="day":
        if not PAPER.is_file() or not PAPER.samefile(Path(__file__).with_name("page.frag")):
            return "unavailable"
        if call("eval","westlands_reading(true)")!="ok":
            return "unavailable"
    elif request=="clear" and prior=="warm":
        if call("eval","westlands_reading(false)")!="ok":
            return "unknown"
    else:
        return prior
    return current()


if __name__=="__main__":
    try:
        if len(sys.argv)!=2 or sys.argv[1] not in ("look","read","clear"):
            raise SystemExit(2)
        print(apply(sys.argv[1]))
    except (OSError,ValueError,subprocess.SubprocessError):
        print("unknown")

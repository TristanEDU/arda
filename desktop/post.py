#!/usr/bin/python3 -I
"""On-demand view of the existing Omarchy stores. Never create a second history.

The book gets plain text in memory. Only a row number and a file revision can
return as arguments. Copy from the same revision, or ask for a new selection.
"""
import base64
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import sys

HOME = Path.home()
PATH = HOME / ".local/state/omarchy/clipboard-history.json"
IMAGES = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "omarchy/clipboard-images"
MAX_HISTORY = 32 * 1024 * 1024
MAX_IMAGE = 48 * 1024 * 1024
PREVIEW = 2400
MAX_ROWS = 500

class Stale(Exception):
    pass

def content(path, limit):
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(fd, "rb") as handle:
        s = os.fstat(fd)
        if s.st_uid != os.getuid() or not stat.S_ISREG(s.st_mode) or s.st_size > limit:
            raise Stale
        data = handle.read(limit+1)
        end = os.fstat(fd)
        if len(data) != s.st_size or end.st_mtime_ns != s.st_mtime_ns:
            raise Stale
        return data, s

def snapshot():
    raw,s = content(PATH,MAX_HISTORY)
    items=json.loads(raw or b"[]")
    if not isinstance(items,list):
        raise Stale
    rev = ".".join(map(str,(s.st_dev,s.st_ino,s.st_size,s.st_mtime_ns)))
    return rev, items[:MAX_ROWS]

def row(item):
    if isinstance(item,str):
        item={"type":"text","text":item}
    if not isinstance(item,dict):
        return
    kind=item.get("type",item.get("kind"))
    if kind=="text" and isinstance(item.get("text"),str) and item["text"].strip():
        text=item["text"]
        return {"kind":"text","body":text[:PREVIEW],"length":len(text)}
    if kind=="image" and item.get("mime","image/png")=="image/png":
        return {"kind":"image","body":"","length":0}

def image_bytes(entry):
    path=Path(entry.get("path",""))
    if (path.parent != IMAGES or IMAGES.is_symlink()
            or not re.fullmatch(r"[0-9a-f]{64}\.png",path.name)):
        raise Stale
    data,s = content(path,MAX_IMAGE)
    if entry.get("inode") and str(s.st_ino) != str(entry["inode"]):
        raise Stale
    if not data.startswith(b"\x89PNG\r\n\x1a\n") or data[12:16]!=b"IHDR":
        raise Stale
    return data

def memory(action,selection):
    rev, items=snapshot()
    if action=="list":
        result=[]
        for index,item in enumerate(items):
            record=row(item)
            if record:
                record["key"]=rev+"."+str(index)
                result.append(record)
        return {"rows":result}
    stamp,_,pos=selection.rpartition(".")
    if rev!=stamp or not re.fullmatch(r"[0-9]{1,3}",pos) or int(pos)>=len(items):
        raise Stale
    item=items[int(pos)]
    record=row(item)
    if not record:
        raise Stale
    if record["kind"]=="image":
        data=image_bytes(item)
        mime="image/png"
    else:
        data=(item if isinstance(item,str) else item["text"]).encode()
        mime="text/plain;charset=utf-8"
    if action=="image" and mime=="image/png":
        w,h=(int.from_bytes(data[i:i+4],"big") for i in (16,20))
        if len(data)>8*1024*1024 or w*h>26000000 or min(w,h)<1:
            return {"preview":""}
        return {"preview":"data:image/png;base64,"+base64.b64encode(data).decode("ascii")}
    if action!="copy":
        raise Stale
    subprocess.run(["wl-copy","--type",mime],input=data,stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL,check=True,timeout=4)
    return {"copied":True}

def service(*terms):
    response = subprocess.run(["omarchy-shell", "notify-center", *terms], check=True,
                stdin=subprocess.DEVNULL,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,timeout=3)
    return response.stdout.decode("utf-8","replace").strip()

def letters(action, selection):
    if action=="list":
        data=json.loads(service("historyJson"))
        if not isinstance(data,list):
            raise Stale
        records=[]
        for entry in data[:MAX_ROWS]:
            if not isinstance(entry,dict) or entry.get("transient"):
                continue
            key=str(entry.get("key",""))
            if not re.fullmatch(r"[0-9]{1,18}(-[0-9]{1,12}){0,3}",key):
                continue
            records.append({"key":key,"app":str(entry.get("app") or "Message")[:98],
                     "title":str(entry.get("summary") or "")[:512],
                     "body":str(entry.get("body") or "")[:12288],
                     "read":bool(entry.get("read")),"quiet":bool(entry.get("silenced")),
                     "at":entry.get("timestamp") if type(entry.get("timestamp")) in (int,float) else 0})
        return {"rows":records}
    if action=="readAll":
        return {"updated":service(action)=="ok"}
    if action=="dnd" and selection in ("true","false"):
        return {"updated":service(action,selection)==("on" if selection=="true" else "off")}
    if action in ("invoke","remove") and re.fullmatch(r"[0-9]{1,18}(-[0-9]{1,12}){0,3}",selection):
        return {"updated":service(action,selection)=="ok"}
    raise Stale

def main(argv):
    if len(argv)!=3 or argv[0] not in ("letters","memory"):
        return 2
    try:
        method=letters if argv[0]=="letters" else memory
        result=method(*argv[1:])
        print(json.dumps(result,ensure_ascii=True,allow_nan=False,separators=(",",":")))
    except (Stale,FileNotFoundError):
        print('{"error":"changed"}')
    except (subprocess.SubprocessError, OSError, TypeError, ValueError, RecursionError, OverflowError):
        # Never echo clipboard values, notification text or paths on failure.
        print('{"error":"unavailable"}')
    return 0

if __name__=="__main__":
    sys.exit(main(sys.argv[1:]))

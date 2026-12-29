#!/usr/bin/python3 -I
"""The open Archives volume, owned by one visit to the Council.

The book receives labels and short-lived row numbers. Only the librarian
holds paths and performs actions. No index or automatic recent list.
Only explicit shortcuts are saved. A missing entry can be removed by name.
"""
import base64
from collections import deque
from datetime import datetime
import json
import mimetypes
import os
from pathlib import Path
import stat
import subprocess
import sys
import time
import unicodedata

if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))
import desk
import archive_client
from satchel import Satchel, Unavailable

LIMIT = 1800
EXAMINE = 24000
PICTURE = 14 * 1024 * 1024
PASSAGE = 7500
PACKAGES = {".tgz",".xz",".tbz",".bz2",".tar",".7z",".gz",".zip",".rar",".zst",".iso"}
BOOKS = {".pdf",".epub",".mobi",".odt",".ods",".odp",".docx",".xlsx",".pptx",".doc",".djvu"}
TEXT = {".md",".rst",".org",".tex",".json",".py",".conf",".toml",".sh",".js",".rs",".c",
        ".go",".gd",".gdshader",".cpp",".lua",".qml",".yml",".yaml",".ts",".tsx",".log",".sql"}


class Changed(Exception):
    pass


def label(name):
    # Filenames are not markup. Make control characters and direction
    # overrides visible without changing the actual name used by the opener.
    return "".join("�" if unicodedata.category(c) in {"Cc","Cf","Cs"} else c for c in name)


def stamp(s):
    return (s.st_dev, s.st_ino, s.st_mode, s.st_size, s.st_mtime_ns, s.st_ctime_ns)


def category(path, s):
    if stat.S_ISDIR(s.st_mode):
        return 0, "Folder"
    if not stat.S_ISREG(s.st_mode):
        return 5, "Link" if stat.S_ISLNK(s.st_mode) else "Special file"
    ext = path.suffix.lower()
    mime = mimetypes.guess_type(str(path), strict=False)[0] or ""
    if ext in BOOKS:
        return 1, "Document"
    if ext in PACKAGES:
        return 5, "Archive"
    if mime.startswith("image/"):
        return 2, "Picture"
    if mime.startswith(("video/", "audio/")):
        return 4, "Film" if mime.startswith("video/") else "Sound"
    if mime.startswith("text/") or ext in TEXT or path.name in {"Makefile","README","LICENSE"}:
        return 3, "Writing"
    return 5, "File"


def size_label(n):
    if n < 1024:
        return str(n) + (" byte" if n == 1 else " bytes")
    for unit in ("KiB","MiB","GiB","TiB"):
        n /= 1024
        if n < 1024:
            break
    return f"{n:.1f} {unit}"


def read_preview(path, original, limit):
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(fd, "rb") as stream:
        s = os.fstat(fd)
        if stamp(s) != original or not stat.S_ISREG(s.st_mode):
            raise Changed
        data = stream.read(limit)
        if stamp(os.fstat(fd)) != original or len(data) != min(limit, s.st_size):
            raise Changed
        return data


def thumbnail(data):
    # Only the two named decoders are used. No URL handlers, external
    # resources or plugin-selected file types. Bound the input and output.
    png = data.startswith(b"\x89PNG\r\n\x1a\n")
    if not png and not data.startswith(b"\xff\xd8"):
        return ""
    import gi
    gi.require_version("GdkPixbuf", "2.0")
    from gi.repository import GdkPixbuf
    loader = GdkPixbuf.PixbufLoader.new_with_type("png" if png else "jpeg")
    valid = False
    def dimensions(reader, width, height):
        nonlocal valid
        valid = 0 < width <= 12000 and 0 < height <= 12000 and width * height <= 28000000
        if valid:
            ratio = min(700 / width, 456 / height, 1.)
            reader.set_size(max(1,round(width*ratio)), max(1,round(height*ratio)))
        else:
            reader.set_size(1,1)
    loader.connect("size-prepared", dimensions)
    loader.write(data)
    loader.close()
    pix = loader.get_pixbuf()
    if not valid or pix is None:
        return ""
    pix = pix.apply_embedded_orientation()
    ok, output = pix.save_to_bufferv("png", [], [])
    return "data:image/png;base64," + base64.b64encode(output).decode("ascii") if ok else ""


def preview(path, original):
    if path.suffix.lower() in {".png",".jpg",".jpeg"}:
        if original[3] <= PICTURE:
            content = read_preview(path, original, PICTURE)
            try:
                small = thumbnail(content)
            except Exception:
                small = ""
            if small:
                return {"image":small}
        return {"error":"No small picture available. Open the original with Enter."}
    if path.suffix.lower() in BOOKS | PACKAGES:
        return {"error":"Open this document with Enter."}
    data = read_preview(path, original, PASSAGE*4)
    if b"\x00" not in data:
        try:
            import codecs
            text = codecs.getincrementaldecoder("utf-8-sig")().decode(data, final=len(data)>=original[3])
            text = "".join(c if c in "\n\t" or c.isprintable() else "�" for c in text)
            return {"text":text[:PASSAGE] or "Empty document", "shortened":len(text)>PASSAGE or len(data)<original[3]}
        except UnicodeError:
            pass
    return {"error":"No text preview. Open with Enter."}


def spawn(*cmd):
    subprocess.Popen(cmd, cwd=Path.home(), stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                     stderr=subprocess.DEVNULL, start_new_session=True)
    return {"opened":True}


def verified_directory(path, home):
    if not path.is_relative_to(home) or path.resolve(strict=True) != path or not path.is_dir():
        raise Changed


SHELVES = ("Work", "Downloads", "Documents", "Pictures", "Music")


def places_under(home):
    places = {"Home":home}
    for name in SHELVES:
        try:
            folder = home / name
            if stat.S_ISDIR(folder.lstat().st_mode) and os.access(folder, os.R_OK | os.X_OK):
                places[name] = folder
        except OSError:
            continue
    return places


def shelf_mask(home):
    places = places_under(home)
    return sum(1 << i for i, name in enumerate(SHELVES) if name in places)


class Volume:
    def __init__(self, home):
        self.home = home.resolve(strict=True)
        self.at = self.home
        self.generation = 0
        self.hidden = False
        self.catalog = {}
        self.satchel = Satchel(self.home)
        self.kept = set()
        self.in_satchel = False
        self.places = places_under(self.home)

    def describe(self, target, s, key, parent):
        if s is None:
            return dict(key=key, name=label(target.name), icon=5, kind="Unavailable",
                        folder=False, regular=False, writing=False, missing=True,
                        parent=parent, size="", modified="", kept=True)
        kind, description = category(target,s)
        try:
            date = datetime.fromtimestamp(s.st_mtime).strftime("%d %b %Y   %H:%M")
        except (ValueError,OverflowError,OSError):
            date = ""
        return dict(key=key, name=label(target.name), icon=kind, kind=description,
                    parent=parent, folder=kind==0, regular=stat.S_ISREG(s.st_mode),
                    writing=kind==3, size=size_label(s.st_size) if kind!=0 else "",
                    modified=date, kept=target in self.kept, missing=False)

    def read_pins(self):
        try:
            return self.satchel.read()
        except Unavailable:
            # An unreadable bookmark list must not disable the file browser.
            return []

    def unpack(self, choice=None):
        paths = self.satchel.read()
        items, rows = {}, []
        self.kept = set(paths)
        self.generation += 1
        for p in paths:
            key = f"{self.generation}.{len(items)}"
            s = None
            try:
                verified_directory(p.parent, self.home)
                candidate = p.lstat()
                if stat.S_ISREG(candidate.st_mode) or stat.S_ISDIR(candidate.st_mode):
                    s = candidate
            except (OSError, Changed, RuntimeError):
                pass
            items[key] = (p, stamp(s) if s else None)
            parent = "~" if p.parent == self.home else "~/"+label(str(p.parent.relative_to(self.home)))
            rows.append(self.describe(p, s, key, parent[-180:]))
        self.catalog = items
        self.in_satchel = True
        return {"rows":rows, "at":"Saved locations", "caption":"The Satchel",
                "packed":True, "count":len(paths), "hidden":False, "top":False,
                "places":list(self.places), "limited":False,
                "select":next((k for k,(p,_) in items.items() if p==choice),"")}

    def change_pin(self, key, keep):
        if key not in self.catalog:
            raise Changed
        target, original = self.catalog[key]
        if keep:
            self.select(key)
            if not (stat.S_ISREG(original[2]) or stat.S_ISDIR(original[2])):
                return {"error":"Choose a file or folder to keep."}
        # Removing a bookmark must still work after its file disappears.
        paths = self.satchel.change(target, keep)
        self.kept = set(paths)
        message = "Kept in the satchel" if keep else "Shortcut removed. The original stays in place."
        if self.in_satchel:
            return {**self.unpack(), "message":message}
        return {"pinned":keep, "count":len(paths), "key":key, "message":message}

    def location(self, key):
        if not self.in_satchel:
            return self.at
        path, original = self.select(key)
        return path if stat.S_ISDIR(original[2]) else path.parent

    def browse(self, path, hidden, query=""):
        verified_directory(path, self.home)
        query = query.strip().casefold()[:120]
        before = path.stat()
        locations = deque([path])
        deadline = time.monotonic() + (1.55 if query else .85)
        examined = 0
        batch = []
        limited = False
        while locations and not limited:
            here = locations.popleft()
            try:
                with os.scandir(here) as children:
                    for child in children:
                        if not hidden and child.name.startswith("."):
                            continue
                        examined += 1
                        if len(batch) >= LIMIT or examined > EXAMINE or time.monotonic() > deadline:
                            limited = True
                            break
                        try:
                            s = child.stat(follow_symlinks=False)
                        except OSError:
                            continue
                        is_folder = stat.S_ISDIR(s.st_mode)
                        target = Path(child.path)
                        if query:
                            if is_folder and s.st_dev == before.st_dev:
                                locations.append(target)
                            if query not in child.name.casefold():
                                continue
                        batch.append((not is_folder,child.name.casefold(),target,s))
            except OSError:
                if here == path:
                    raise
        batch.sort(key=lambda v: v[:2])
        items = {}
        rows = []
        self.kept = set(self.read_pins())
        generation = self.generation+1
        for _, _, target, s in batch:
            key = f"{generation}.{len(items)}"
            items[key] = (target,stamp(s))
            nested = target.parent != path
            parent = label(str(target.parent.relative_to(path)))[-180:] if nested else ""
            rows.append(self.describe(target,s,key,parent))
        verified_directory(path, self.home)
        if not os.path.samestat(before, path.stat()):
            raise Changed
        older = self.at
        self.in_satchel = False
        self.catalog, self.at, self.hidden, self.generation = items, path, hidden, generation
        return {"rows":rows, "at":"~" if path==self.home else "~/"+label(str(path.relative_to(self.home))),
                "caption":label(path.name) if path!=self.home else "Home", "hidden":hidden,
                "places":list(self.places), "top":path==self.home, "limited":limited,
                "packed":False, "count":len(self.kept),
                "select":next((k for k,(p,_) in items.items() if p==older),"")}

    def select(self, key):
        if key not in self.catalog:
            raise Changed
        target, revision = self.catalog[key]
        if revision is None:
            raise Changed
        verified_directory(target.parent, self.home)
        if stamp(target.lstat()) != revision:
            raise Changed
        return target, revision

    def perform(self, task):
        action = task.get("action")
        if action in ("refresh","place"):
            self.places = places_under(self.home)
        if action == "satchel":
            return self.unpack()
        if action == "shelf":
            return self.browse(self.at, self.hidden)
        if action in ("keep","release"):
            return self.change_pin(task.get("key"),action=="keep")
        if self.in_satchel:
            if action == "refresh":
                return self.unpack(self.catalog.get(task.get("key"),(None,))[0])
            if action == "up":
                return self.browse(self.at,self.hidden)
            if action in ("search", "hidden"):
                return {"error":"Filter the satchel with / or return to the Archives."}
        if action == "place":
            path = self.places.get(task.get("name"))
            if path is None:
                raise Changed
            return self.browse(path, self.hidden)
        if action == "up":
            return self.browse(self.at.parent if self.at!=self.home else self.at, self.hidden)
        if action == "refresh":
            return self.browse(self.at, self.hidden)
        if action == "hidden":
            return self.browse(self.at, not self.hidden)
        if action == "search":
            return self.browse(self.at, self.hidden, task.get("name",""))
        if action == "original":
            where = self.location(task.get("key"))
            verified_directory(where, self.home)
            return spawn("uwsm-app", "--", archive_client.program(), where.as_uri())
        if action == "terminal":
            with desk.session() as deskwork:
                where = self.location(task.get("key"))
                verified_directory(where, self.home)
                return {"desk":deskwork.start(False, where, prepare=desk.first_frame)}
        target, revision = self.select(task.get("key"))
        mode = revision[2]
        if stat.S_ISDIR(mode) and action == "open":
            return self.browse(target, self.hidden)
        if not stat.S_ISREG(mode):
            return {"error":"Use O for links and special files."}
        if action == "preview":
            return preview(target, revision)
        kind, _ = category(target, target.lstat())
        if action == "write":
            if kind != 3:
                return {"error":"Select a text document to edit."}
            with desk.session() as deskwork:
                self.select(task.get("key"))
                return {"desk":deskwork.start(True, target.parent, target, desk.first_frame)}
        if action == "open":
            if mode & 0o111 or target.suffix.lower() in {".desktop",".appimage",".exe",".jar",".run",".command",".sh"}:
                return {"error":"Use O for executable files."}
            self.select(task.get("key"))
            return spawn("xdg-open", target.as_uri())
        raise Changed


def main():
    if sys.argv[1:] == ["--shelves"]:
        print(shelf_mask(Path.home()))
        return
    volume = Volume(Path.home())
    for raw in sys.stdin:
        try:
            request = json.loads(raw)
            reply = volume.perform(request)
        except (Changed, FileNotFoundError):
            reply = {"error":"This entry changed. Press F5 and choose again."}
        except Unavailable:
            reply = {"error":"Satchel unavailable. Press 1 for Home."}
        except OverflowError:
            reply = {"error":"The satchel is full. Remove a shortcut first."}
        except desk.DeskError as exc:
            reply = {"error":str(exc)}
        except (OSError, ValueError, RuntimeError, KeyError, TypeError, subprocess.SubprocessError):
            reply = {"error":"Unavailable here. Try the file manager with O."}
        print(json.dumps(reply,separators=(",",":")), flush=True)


if __name__ == "__main__":
    main()

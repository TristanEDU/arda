"""Exact payload inventory shared by the offline installer and packager."""

from dataclasses import dataclass
from hashlib import file_digest
import json
import os
from pathlib import Path
import re
import shutil
import stat

MANIFEST = "MANIFEST.json"
SCHEMA = "westlands-payload-v1"
REV = re.compile("[0-9a-f]{40}")
SHA = re.compile("[0-9a-f]{64}")
VERSION = re.compile(r"[0-9]+\.[0-9]+\.[0-9]+(?:-[A-Za-z0-9.]+)?")
ESSENTIAL = {
    "arda", "VERSION", "revision", "LICENSE", "ASSETS.md", "NOTICE.md",
    "licenses/CC-BY-NC-4.0.txt", "licenses/Omarchy.txt", "licenses/Wayland-protocols.txt",
    "licenses/Godot.txt", "licenses/Godot-third-party.txt", "study/OFL-cinzel.txt",
    "preview/bundle.py", "preview/install.py", "desktop/profile.py",
    "desktop/layer.py", "desktop/porter.py", "desktop/desk.py", "desktop/first-leaf.jpg",
    "desktop/arda/main.cpp", "study/project.godot", "study/main.tscn",
    "study/.godot/global_script_class_cache.cfg", "runtime/godot", "runtime/bin/arda",
    "runtime/renderer/LICENSE.txt", "runtime/renderer/COPYRIGHT.txt",
    "theme/75-westlands", "theme/westlands", "theme/hyprland.lua", "theme/colors.toml",
    "theme/shell.qml", "theme/Folio.qml", "theme/Roads.qml", "theme/Almanac.qml",
    "theme/backgrounds/0-study.jpg", "theme/backgrounds/1-rivendell.jpg",
    "theme/backgrounds/2-shire.jpg", "theme/backgrounds/3-gondor.jpg",
    "theme/backgrounds/4-mordor.jpg", "theme/fonts/OFL.txt", "theme/fonts/OFL-cinzel.txt",
}


class Problem(Exception):
    pass


def require(condition, explanation):
    if not condition:
        raise Problem(explanation)


def digest(path):
    with path.open("rb") as handle:
        return file_digest(handle, "sha256").hexdigest()


def plain(path):
    info = path.lstat()
    require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1, f"Expected regular file at {path}")
    require(not info.st_mode & 0o6022, f"Unsafe file mode on {path}")
    return info


def relative(name):
    p = Path(name)
    require(not p.is_absolute() and p.as_posix() == name and p.parts and ".." not in p.parts
            and name.isprintable() and "\\" not in name, f"Invalid entry {name!r}")
    return p


def tree(root):
    require(root.is_dir() and not root.is_symlink(), f"Expected an ordinary folder at {root}")
    result = {}
    for base, dirs, files in os.walk(root, onerror=raise_error):
        top = Path(base)
        require(not top.lstat().st_mode & 0o022, f"Group or world writable folder at {top}")
        for name in dirs:
            p = top / name
            require(not p.is_symlink(), f"Linked folder at {p}")
        if base != str(root):
            require(dirs or files, f"Unexpected empty folder at {base}")
        for name in files:
            p = top / name
            info = plain(p)
            key = p.relative_to(root).as_posix()
            relative(key)
            if key != MANIFEST:
                result[key] = (info.st_size, bool(info.st_mode & 0o100))
    return result


def raise_error(error):
    raise error


def write_inventory(root):
    entries = {name: [digest(root / name), size, execute]
               for name, (size, execute) in sorted(tree(root).items())}
    record = {"schema": SCHEMA, "files": entries}
    with (root / MANIFEST).open("x") as f:
        json.dump(record, f, indent=2, sort_keys=True)
        f.write("\n")


@dataclass(frozen=True)
class Bundle:
    root: Path
    revision: str
    version: str
    checksum: str
    files: dict

    @property
    def size(self):
        return sum(data[1] for data in self.files.values())

    def copy(self, dest):
        # Copy only inventoried paths, without preserving links or owner metadata.
        for name, (_, _, executable) in self.files.items():
            output = dest / name
            output.parent.mkdir(mode=0o700, exist_ok=True, parents=True)
            shutil.copyfile(self.root / name, output, follow_symlinks=False)
            require(not output.is_symlink(), f"Source changed for {name}")
            output.chmod(0o700 if executable else 0o600)
        shutil.copyfile(self.root / MANIFEST, dest / MANIFEST)
        return verify(dest, self.checksum, self.revision)


def verify(root, checksum=None, revision=None):
    path = root / MANIFEST
    require(path.exists(), "This command needs the extracted Linux preview archive. "
            "A Git checkout contains the source and build tools only.")
    require(plain(path).st_size < 8 * 1024**2, "Unexpected manifest size")
    found = digest(path)
    require(checksum is None or checksum == found, "Release manifest changed")
    manifest = json.loads(path.read_text())
    require(isinstance(manifest, dict) and manifest.get("schema") == SCHEMA,
            "Unknown release manifest")
    files = manifest.get("files")
    require(isinstance(files, dict) and ESSENTIAL <= files.keys(), "Incomplete preview manifest")
    if "runtime/folio" in files:
        require("runtime/Folio.LICENSE" in files, "Missing Files license")
    actual = tree(root)
    difference = actual.keys() ^ files.keys()
    require(not difference, f"Unexpected or missing files — {', '.join(sorted(difference)[:3])}")
    for name, (size, executable) in actual.items():
        entry = files[name]
        require(isinstance(entry, list) and len(entry) == 3 and entry[1:] == [size, executable]
                and digest(root / name) == entry[0], f"Changed file or permissions — {name}")
    for name in ("arda", "theme/westlands", "theme/75-westlands",
                 "runtime/godot", "runtime/renderer/godot", "runtime/folio", "runtime/bin/arda"):
        if name in files:
            require(files[name][2], f"Permission to execute is missing — {name}")
    commit = (root / "revision").read_text().strip()
    version = (root / "VERSION").read_text().strip()
    require(REV.fullmatch(commit) and (revision is None or commit == revision),
            "Unexpected release identifier")
    require(VERSION.fullmatch(version), "Invalid version")
    return Bundle(root, commit, version, found, files)

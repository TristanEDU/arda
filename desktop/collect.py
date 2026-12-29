"""Build the room from only the binaries its Godot sidecars reference."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys


def files_for_release(room: Path, source: Path):
    imported = source / ".godot/imported"
    files = set()
    for sidecar in sorted(room.rglob("*.import")):
        # Each source currently exports exactly one binary for desktop Vulkan.
        ref = re.search(r"^dest_files=(.*)$", sidecar.read_text(), re.M)
        names = json.loads(ref[1]) if ref else []
        match = re.fullmatch(r"res://\.godot/imported/([^/]+-[0-9a-f]{32})((?:\.[a-z0-9_]+)+)", names[0]) if len(names) == 1 else None
        if not match or (source / sidecar.relative_to(room)).read_bytes() != sidecar.read_bytes():
            raise ValueError(f"Invalid or changed import settings for {sidecar.name}")
        stem, suffix = match.groups()
        output = imported / (stem + suffix)
        info = imported / (stem + ".md5")
        # Godot's own cache checksums catch stale or interrupted imports.
        if info.is_symlink():
            raise ValueError(f"Invalid cache metadata for {output.name}")
        checks = info.read_text()
        for key, path in [("source", sidecar.with_suffix("")), ("dest", output)]:
            if path.is_symlink() or not path.is_file():
                raise ValueError(f"Missing asset {path.name}")
            with path.open("rb") as handle:
                digest = hashlib.file_digest(handle, "md5").hexdigest()
            if f'{key}_md5="{digest}"' not in checks.splitlines():
                raise ValueError(f"Stale {key} for {output.name}")
        files.add(output)
    if not files:
        raise ValueError("Missing study resource declarations")
    return sorted(files)


def project_indexes(source: Path):
    # The release template reads the class cache even in a project
    # with zero globally named scripts. Neither file is editor state.
    for name in ("global_script_class_cache.cfg", "uid_cache.bin"):
        index = source / ".godot" / name
        if name == "uid_cache.bin" and not index.exists():
            continue
        if not index.is_file() or index.is_symlink():
            raise ValueError(f"Missing or invalid project index {name}")
        yield index


if __name__ == "__main__":
    room, source = map(Path, sys.argv[1:])
    try:
        assets = files_for_release(room, source)
        indexes = list(project_indexes(source))
    except (OSError, ValueError) as exc:
        sys.exit(f"{exc}. Reimport with the pinned Godot editor first.")
    dst = room / ".godot/imported"
    dst.mkdir()
    subprocess.run(["cp", "-p", "--reflink=auto", "--", *assets, dst], check=True)
    subprocess.run(["cp", "-p", "--", *indexes, dst.parent], check=True)

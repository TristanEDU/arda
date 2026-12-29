"""Only paths explicitly kept by the reader. No automatic recent files."""
import fcntl
import json
import os
from pathlib import Path
import stat
import tempfile

CAPACITY = 128
MAX_BYTES = 4 * 1024 * 1024


class Unavailable(Exception):
    pass


class Satchel:
    def __init__(self, home):
        self.home = home
        self.directory = home / ".local/state/omarchy"
        self.path = self.directory / "westlands-satchel.json"

    def check_path(self):
        if self.directory.resolve() != self.directory:
            raise Unavailable

    def unpack(self):
        self.check_path()
        try:
            fd = os.open(self.path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        except FileNotFoundError:
            return []
        with os.fdopen(fd, "rb") as handle:
            s = os.fstat(fd)
            if (s.st_uid != os.getuid() or not stat.S_ISREG(s.st_mode)
                    or s.st_size > MAX_BYTES or s.st_mode & 0o077):
                raise Unavailable
            raw = handle.read(MAX_BYTES+1)
            if len(raw) != s.st_size:
                raise Unavailable
        obj = json.loads(raw)
        if not isinstance(obj, dict) or obj.get("version") != 1:
            raise Unavailable
        names = obj.get("keep")
        if not isinstance(names, list) or len(names) > CAPACITY:
            raise Unavailable
        paths = []
        for name in names:
            if not isinstance(name, str) or not name or "\0" in name:
                raise Unavailable
            p = Path(name)
            if p.is_absolute() or not p.parts or ".." in p.parts or str(p) != name:
                raise Unavailable
            paths.append(self.home / p)
        if len(set(paths)) != len(paths):
            raise Unavailable
        return paths

    def read(self):
        try:
            return self.unpack()
        except (OSError, ValueError, RecursionError, RuntimeError):
            raise Unavailable from None

    def change(self, path, keep):
        """Merge one addition or removal under lock, even with two readers."""
        if not path.is_relative_to(self.home) or path == self.home or ".." in path.parts:
            raise Unavailable
        try:
            self.check_path()
            self.directory.mkdir(mode=0o700, parents=True, exist_ok=True)
            self.check_path()
            fd = os.open(self.directory, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                paths = self.read()
                if (path in paths) == keep:
                    return paths
                if keep:
                    if len(paths) >= CAPACITY:
                        raise OverflowError
                    paths.insert(0, path)
                else:
                    paths.remove(path)
                data = json.dumps({"version":1, "keep":[str(p.relative_to(self.home)) for p in paths]},
                                  ensure_ascii=True, separators=(",",":")).encode()+b"\n"
                if len(data) > MAX_BYTES:
                    raise OverflowError
                with tempfile.NamedTemporaryFile(dir=self.directory, delete=False) as temp:
                    try:
                        temp.write(data)
                        temp.flush()
                        os.fsync(temp.fileno())
                        temp.close()
                        os.replace(temp.name,self.path)
                        os.fsync(fd)
                    finally:
                        Path(temp.name).unlink(missing_ok=True)
                return paths
            finally:
                os.close(fd)
        except (OSError, ValueError, RuntimeError):
            raise Unavailable from None

if __name__ == "__main__":
    import sys
    if sys.argv[1:] != ["--markers"]:
        raise SystemExit(2)
    try:
        print(min(len(Satchel(Path.home()).read()), 3))
    except Unavailable:
        pass

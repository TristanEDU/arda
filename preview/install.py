"""Per-user deployment. Theme selection always goes through Omarchy."""

import argparse
from contextlib import contextmanager
from copy import deepcopy
import fcntl
import json
import os
from pathlib import Path
import platform
import re
import shutil
import stat
import subprocess
import sys
import time
import tempfile

from desktop.graphics import problem as graphics_problem
from preview.bundle import REV, SHA, Problem, plain, require, verify

ROOT = Path(__file__).resolve().parents[1]
SLUG = "lord-of-the-rings"
KEY = "westlands-preview-v1"
THEME = re.compile(r"[A-Za-z0-9][A-Za-z0-9_. -]{0,127}")
COMMANDS = """omarchy omarchy-version omarchy-theme-list omarchy-theme-set omarchy-shell omarchy-hook omarchy-toggle-bar
omarchy-theme-bg-set omarchy-menu omarchy-launch-files hyprctl qs python3
flock timeout readlink realpath jq bash""".split()
LIBRARIES = """libvulkan.so.1 libwayland-client.so.0 libwayland-egl.so.1
libxkbcommon.so.0 libEGL.so.1 libGLESv2.so.2 libpng16.so.16 libsndfile.so.1
libpulse.so.0 libstdc++.so.6""".split()


def exists(path):
    return path.is_symlink() or path.exists()


def link_matches(path, target):
    return path.is_symlink() and os.readlink(path) == str(target)


def atom(path, data):
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as out:
        tmp = Path(out.name)
        json.dump(data, out, sort_keys=True)
        out.write("\n")
        out.flush()
        os.fsync(out.fileno())
    try:
        tmp.replace(path)
    finally:
        tmp.unlink(missing_ok=True)


def private_json(path):
    info = plain(path)
    require(info.st_uid == os.getuid() and info.st_size < 1024**2,
            f"Unexpected management record at {path}")
    data = json.loads(path.read_text())
    require(isinstance(data, dict) and data.get("format") == KEY,
            f"Unknown management record at {path}")
    return data


def check_record(data):
    if data is None:
        return
    require(isinstance(data, dict) and data.get("format") == KEY, "Invalid installation record")
    installed = data.get("releases")
    require(isinstance(installed, dict) and installed and
            all(REV.fullmatch(k) and isinstance(v, str) and SHA.fullmatch(v)
                for k, v in installed.items()), "Invalid list of releases")
    require(data.get("current") in installed and
            (data.get("previous") is None or data["previous"] in installed) and
            THEME.fullmatch(data["home"]) and data["home"] != SLUG,
            "Invalid installation state")


def run(*args, timeout=5, env=None):
    return subprocess.run(args, text=True, capture_output=True, timeout=timeout,
                          check=True, env=env).stdout.strip()


def compatible():
    require(platform.system() == "Linux" and platform.machine() == "x86_64",
            "The preview binary requires x86-64 Linux")
    require(sys.version_info >= (3, 11), "Use Python 3.11 or newer")
    missing = [cmd for cmd in COMMANDS if not shutil.which(cmd)]
    require(not missing, "Missing desktop commands — " + ", ".join(missing))
    missing = [lib for lib in LIBRARIES if not (Path("/usr/lib") / lib).is_file()]
    require(not missing, "Missing desktop libraries — " + ", ".join(missing))
    version = run("omarchy-version")
    match = re.match(r"^(\d+)\.(\d+)\.", version)
    require(match and tuple(map(int, match.groups())) >= (4, 6),
            f"Omarchy {version} needs the Lua and Quickshell desktop from 4.6 or newer")
    if not version.startswith("4.6."):
        print(f"Omarchy {version} is untested. Verify the Lua API and keep another theme available.")
    require((Path(os.getenv("OMARCHY_PATH", "/usr/share/omarchy")) /
             "default/hypr/bindings/applications.lua").is_file(), "Missing Omarchy Lua bindings")
    return version


class Installation:
    def __init__(self):
        self.home = Path.home()
        self.conf = self.home / ".config/omarchy"
        self.state = self.home / ".local/state/omarchy"
        self.desk = self.state / "westlands"
        self.store = self.home / ".local/share/westlands"
        self.releases = self.store / "releases"
        self.theme = self.conf / "themes" / SLUG
        self.hook = self.conf / "hooks/theme-set.d/75-westlands"
        self.active = self.desk / "active"
        self.index = self.store / "preview.json"
        self.journal = self.store / "preview-pending.json"
        self.links = {self.hook: self.active / "theme/75-westlands",
                      self.theme: self.active / "theme"}
        self.runtime = Path(os.environ.get("XDG_RUNTIME_DIR", "/nonexistent"))

    def paths(self):
        require(os.getuid() != 0, "Run Arda as your desktop user, without sudo")
        require(self.home.is_absolute() and self.home != Path("/") and self.home.resolve() == self.home
                and str(self.home).isprintable() and not any(c in str(self.home) for c in "%?#"),
                "Use a normal absolute home path without URL escapes")
        for var, default in (("XDG_CONFIG_HOME", ".config"), ("XDG_STATE_HOME", ".local/state"),
                             ("XDG_DATA_HOME", ".local/share")):
            val = os.environ.get(var)
            require(not val or Path(val) == self.home / default,
                    f"The preview needs the default {var} location")
        for end in (self.theme.parent, self.hook.parent, self.desk, self.releases,
                    self.state / "current", self.state / "theme-backgrounds"):
            for p in (end, *end.parents):
                if exists(p):
                    st = p.lstat()
                    require(stat.S_ISDIR(st.st_mode) and st.st_uid == os.getuid()
                            and not st.st_mode & 0o022,
                            f"Use owned folders without links or shared write access — {p}")
                if p == self.home:
                    break
        require(self.conf.is_dir() and self.state.is_dir(), "Start Omarchy once before installing")

    def selected(self):
        path = self.state / "current/theme.name"
        require(path.is_file(), "No current theme. Start Omarchy and select a theme first.")
        current = path.read_text().strip()
        require(THEME.fullmatch(current), "Unexpected Omarchy theme name")
        return current

    def info(self):
        if not exists(self.index):
            return None
        data = private_json(self.index)
        check_record(data)
        return data

    def check_destination(self, data):
        # Only an initial install claims the slug. On removal Omarchy may
        # have written theme-backgrounds/<slug> since the install.
        self.check_links(data)
        if data is None:
            occupied = (self.desk / "chrome.json", self.desk / "before", self.desk / "plain",
                        self.conf / "backgrounds" / SLUG, self.state / "theme-backgrounds" / SLUG)
            self.reject_existing(occupied)
            self.check_integrations(first=True)

    def reject_existing(self, paths):
        collisions = [str(p.relative_to(self.home)) for p in paths if exists(p)]
        require(not collisions, "Existing theme or installation left untouched — "
                + ", ".join(collisions))

    def check_links(self, data):
        if data is None:
            self.reject_existing((*self.links, self.active))
            return
        for path, target in self.links.items():
            require(link_matches(path, target), f"Managed link changed — {path}")
        require(link_matches(self.active, self.releases / data["current"]),
                "The active release link changed. The preview will leave it untouched.")

    def installed(self, data, key="current"):
        require(data is not None, "No managed preview. Run ./arda install first.")
        rev = data[key]
        require(rev is not None, "There is no previous release")
        return verify(self.releases / rev, data["releases"][rev], rev)

    @contextmanager
    def guard(self, theme_lock=False):
        self.paths()
        # No config files are created by doctor or status. Serialise cooperating
        # managers separately from the compositor's theme swap.
        fd = os.open(self.state, os.O_DIRECTORY | os.O_RDONLY | os.O_NOFOLLOW)
        other = None
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            if theme_lock:
                base = self.runtime
                require(base.is_absolute() and not base.is_symlink() and base.is_dir()
                        and base.stat().st_uid == os.getuid() and not base.stat().st_mode & 0o022,
                        "Run inside the user's session with a private XDG_RUNTIME_DIR")
                other = os.open(base / "omarchy-theme-set.lock",
                                os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW | os.O_NONBLOCK, 0o600)
                st = os.fstat(other)
                require(stat.S_ISREG(st.st_mode) and st.st_uid == os.getuid()
                        and st.st_nlink == 1, "Unexpected theme lock")
                fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)
            yield
        finally:
            if other is not None:
                os.close(other)
            os.close(fd)

    def away(self):
        require(self.selected() != SLUG, "Switch to a different theme first with ./arda leave")
        require(not exists(self.desk / "chrome.json"),
                "Omarchy is still restoring the bar and dock. Retry or run ./arda repair.")
        # Only active shell clients block an upgrade. A parked, detached
        # renderer detects the release link change and evicts itself.
        if self.theme.is_dir() and os.environ.get("WAYLAND_DISPLAY") and shutil.which("qs"):
            check = subprocess.run(["qs", "ipc", "-p", self.theme / "shell.qml", "call",
                                    "fellowship", "status"], capture_output=True, timeout=3)
            require(check.returncode != 0 or not check.stdout.strip(),
                    "The Council is still closing. Try again in a moment.")

    def new_state(self, data, release):
        new = deepcopy(data) if data else {
            "format": KEY, "home": self.selected(), "current": None, "releases": {},
        }
        rev = release.revision
        require(new["releases"].get(rev, release.checksum) == release.checksum,
                "This revision already exists with different bytes")
        new.update(previous=new["current"], current=rev)
        new["releases"][rev] = release.checksum
        check_record(new)
        return new

    def sync_links(self, target, alternate):
        """All link targets are derived locally, never read as paths from a journal."""
        allowed = {self.releases / item["current"] for item in (target, alternate) if item}
        for path, dest in self.links.items():
            require(not exists(path) or link_matches(path, dest), f"Link occupied — {path}")
        require(not exists(self.active) or any(link_matches(self.active, x) for x in allowed),
                "Cannot replace an unrelated active link")
        if target is None:
            for path in (self.theme, self.hook, self.active):
                path.unlink(missing_ok=True)
        else:
            folder = self.releases / target["current"]
            require(folder.is_dir() and not folder.is_symlink(), "Missing preview folder")
            if not link_matches(self.active, folder):
                with tempfile.TemporaryDirectory(dir=self.desk) as work:
                    staged = Path(work) / "active"
                    staged.symlink_to(folder)
                    staged.replace(self.active)
            for path, dest in self.links.items():
                if not exists(path):
                    path.symlink_to(dest)
        self.check_links(target)

    def wait_for_clients(self, data, timeout=12.0):
        """After detaching the active link, allow the retained room to drain.

        Only compare executable paths of our own uid. A live Files window
        remains yours to close. Never inspect arguments or signal a process.
        """
        programs = {
            str(self.releases / rev / "runtime" / tool)
            for rev in data["releases"] for tool in
            ("godot", "renderer/godot", "bin/arda", "folio")
        }
        proc = Path("/proc")
        require((proc / "self/exe").exists(), "Cannot check for running desktop clients")
        until = time.monotonic() + timeout
        while True:
            pending = False
            for process in proc.iterdir():
                if not process.name.isdecimal():
                    continue
                try:
                    if process.stat().st_uid != os.getuid():
                        continue
                    target = os.readlink(process / "exe")
                except (ProcessLookupError, FileNotFoundError, PermissionError):
                    continue
                if target in programs:
                    require(not target.endswith("/folio"),
                            "An Arda Files window is still open. Close it before removal.")
                    pending = True
                    break
            if not pending:
                return
            require(time.monotonic() < until,
                    "The renderer is still closing. Installation retained. Retry in a moment.")
            time.sleep(0.12)

    def transaction(self, before, after):
        require(not exists(self.journal), "Run ./arda repair to finish the prior change")
        self.check_links(before)
        atom(self.journal, {"format": KEY, "before": before, "after": after})
        try:
            self.sync_links(after, before)
            if after:
                atom(self.index, after)
            else:
                self.wait_for_clients(before)
                self.index.unlink()
        except BaseException:
            if self.info() == before:
                self.sync_links(before, after)
                self.journal.unlink()
            raise
        self.journal.unlink()

    def repair(self):
        if exists(self.journal):
            require(self.selected() != SLUG, "Switch away from the theme before repair")
            entry = private_json(self.journal)
            old, new = entry["before"], entry["after"]
            check_record(old)
            check_record(new)
            keep = self.info()
            require(keep in (old, new), "The installation record no longer matches the pending change")
            if keep:
                self.installed(keep)
            self.sync_links(keep, new if keep == old else old)
            self.journal.unlink()
            print("Recovered the last committed installation.")
        if exists(self.desk / "chrome.json"):
            data = self.info()
            self.check_links(data)
            bundle = self.installed(data)
            require(self.selected() != SLUG, "Leave the theme before restoring the dock")
            self.unlocked()
            subprocess.run([sys.executable, "-IB", bundle.root / "desktop/profile.py"],
                           timeout=110, check=True)
            print("Restored the prior bar and dock settings.")
        print("No pending changes.")

    def deploy(self, data, release):
        # Intermediate directories created by mkdir(parents=True) inherit
        # the umask. Keep every new management directory private even on
        # desktops configured for group-writable project files.
        previous = os.umask(0o077)
        try:
            self.install_release(data, release)
        finally:
            os.umask(previous)

    def install_release(self, data, release):
        compatible()
        self.check_destination(data)
        if data:
            current = self.installed(data)
            if current.revision == release.revision:
                require(current.checksum == release.checksum,
                        "The installed revision has different bytes")
                print(f"Arda {release.version} is already installed and verified.")
                return
            self.check_integrations()
        self.away()
        new = self.new_state(data, release)
        for folder in (self.releases, self.desk, self.theme.parent, self.hook.parent):
            folder.mkdir(mode=0o700, exist_ok=True, parents=True)
        dest = self.releases / release.revision
        created = False
        try:
            if exists(dest):
                # An exact copy may be left by an interrupted initial install.
                verify(dest, release.checksum, release.revision)
            else:
                need = release.size + 128 * 1024**2
                require(shutil.disk_usage(self.releases).free >= need,
                        f"Allow at least {need // 1024**2 + 1} MiB of free space")
                with tempfile.TemporaryDirectory(prefix=".preparing-", dir=self.releases) as tmp:
                    staged = Path(tmp) / "release"
                    staged.mkdir(mode=0o700)
                    release.copy(staged)
                    require(not exists(dest), "Release folder changed during setup")
                    staged.rename(dest)
                    created = True
            self.away()
            self.transaction(data, new)
        except BaseException:
            if created and not exists(self.journal) and self.info() == data and not link_matches(self.active, dest):
                verify(dest, release.checksum, release.revision)
                shutil.rmtree(dest)
            raise
        print(f"Arda {release.version} installed for this user. Your current theme is unchanged.")
        print("Enter with ./arda enter or select Lord Of The Rings in Omarchy.")

    def rollback(self, data):
        self.away()
        self.check_links(data)
        self.installed(data)
        prior = self.installed(data, "previous")
        self.check_integrations()
        self.transaction(data, self.new_state(data, prior))
        print(f"Restored Arda {prior.version} ({prior.revision[:10]}).")

    def uninstall(self, data):
        if data is None:
            print("No managed preview installed. No changes.")
            return
        self.away()
        self.check_links(data)
        self.check_integrations()
        paths = []
        for rev, checksum in data["releases"].items():
            path = self.releases / rev
            verify(path, checksum, rev)
            paths.append(path)
        # Remove no unrecognised content. Keep the world, bookmarks and
        # preference files. If the user saved an unrelated background, keep it.
        memory = self.state / "theme-backgrounds" / SLUG
        forget = False
        if memory.is_file() and not memory.is_symlink() and memory.stat().st_size < 4096:
            remembered = Path(os.fsdecode(memory.read_bytes().rstrip(b"\n")))
            roots = [self.state / "current/theme", self.theme, *(p / "theme" for p in paths)]
            forget = (remembered.parent in [p / "backgrounds" for p in roots]
                      and remembered.name in {"0-study.jpg", "1-rivendell.jpg", "2-shire.jpg",
                                               "3-gondor.jpg", "4-mordor.jpg"})
        self.transaction(data, None)
        if forget:
            memory.unlink(missing_ok=True)
        for path in paths:
            shutil.rmtree(path)
        for path in (self.releases, self.store):
            try:
                path.rmdir()
            except OSError:
                pass
        print("Removed the managed theme, hook, and preview releases. Personal settings and files remain.")

    def check_integrations(self, first=False):
        # Each menu and passive event helper is paired with its own release.
        # Switching to a different version first could leave it unremovable.
        menu = self.conf / "plugins/westlands.gate"
        if first:
            self.reject_existing((menu,))
        require(not exists(menu), "An optional menu is present. Run ./arda menu off "
                "or preserve your edited plugin elsewhere.")
        codex = self.home / ".codex/hooks.json"
        if exists(self.store / "signals") and codex.is_file():
            require(b".local/share/westlands/signals/" not in codex.read_bytes(),
                    "Existing Arda events left untouched. Unstage them with their original installer.")

    def unlocked(self):
        require(os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") and os.environ.get("WAYLAND_DISPLAY"),
                "Run this command in your Hyprland session")
        require(run("omarchy-shell", "lock", "isLocked") == "false",
                "Unlock Omarchy before changing themes")

    def switch(self, slug):
        require(THEME.fullmatch(slug), "Unexpected theme name")
        require(slug in run("omarchy-theme-list", "--folders").splitlines(),
                "Saved theme is unavailable. Select a different theme from Omarchy instead.")
        self.unlocked()
        env = dict(os.environ, OMARCHY_THEME_WAIT="1")
        for var in ("OMARCHY_THEME_HEADLESS", "OMARCHY_THEME_OFFLINE", "OMARCHY_THEME_SKIP_BACKGROUND"):
            env.pop(var, None)
        subprocess.run(["omarchy", "theme", "set", slug], env=env, check=True, timeout=150)
        require(self.selected() == slug, "Omarchy selected another theme during the switch")

    def switch_on(self, data):
        compatible()
        self.check_links(data)
        release = self.installed(data)
        old = self.selected()
        if old == SLUG:
            print("Already selected. No background change.")
            return
        self.unlocked()
        require(not run("hyprctl", "configerrors"), "Resolve existing Hyprland configuration errors first")
        require(not exists(self.desk / "plain"), "A plain-mode flag is present. Leave it in place for recovery.")
        data["home"] = old
        atom(self.index, data)
        try:
            self.switch(SLUG)
            require(not run("hyprctl", "configerrors"), "Hyprland reported a configuration error")
            ok = run("qs", "ipc", "-p", str(self.theme / "shell.qml"), "call", "fellowship", "status")
            require(ok, "Council did not answer")
        except (OSError, Problem, subprocess.SubprocessError):
            if self.selected() == SLUG:
                print("Entry failed. Asking Omarchy to restore the last theme.", file=sys.stderr)
                self.switch(old)
            raise
        print(f"Arda {release.version} selected. Super + R opens the Council.")
        print("Leave with ./arda leave or choose another Omarchy theme.")

    def switch_off(self, data):
        require(data, "No managed preview. Select another theme through Omarchy.")
        if self.selected() != SLUG:
            print("Another theme is already active.")
            return
        # Exiting remains possible even if application files are damaged.
        self.switch(data["home"])
        require(not exists(self.desk / "chrome.json"),
                "The theme changed but dock recovery is pending. Run ./arda repair.")
        print("Previous theme selected.")

    def extra(self, data, name, action):
        self.check_links(data)
        release = self.installed(data)
        tool = release.root / "desktop" / ("gateway" if name == "menu" else "hooks")
        verb = {"on": "install", "off": "restore"}.get(action, action)
        if name == "menu" and action != "check":
            self.unlocked()
        subprocess.run([sys.executable, "-IB", tool, verb], check=True, timeout=90)

    def report(self, data, doctor):
        if data is None:
            print("No preview managed by this installer.")
        else:
            print("Installed revision", data["current"])
            if data["previous"]:
                print("Rollback available", data["previous"])
            print("Selected" if self.selected() == SLUG else "Installed, another theme is active")
            print("Menu files present" if exists(self.conf / "plugins/westlands.gate")
                  else "Standard Omarchy menu")
            print("Renderer reuse disabled" if exists(self.desk / "no-reuse")
                  else "Renderer reuse subject to power, memory and lock checks")
        if not doctor:
            return
        print("Omarchy", compatible())
        missing = [cmd for cmd in ("inotifywait", "wl-copy", "folio", "ghostty", "nvim",
                                   "wpctl", "nmcli", "bluetoothctl") if not shutil.which(cmd)]
        if missing:
            print("Optional commands missing —", ", ".join(missing))
        if data:
            self.check_links(data)
            here = self.installed(data)
            print(f"Verified installed version {here.version} ({len(here.files)} files).")
            if self.selected() == SLUG:
                print("Council", run("qs", "ipc", "-p", str(self.theme / "shell.qml"), "call",
                                     "fellowship", "status"))
        if exists(ROOT / "MANIFEST.json"):
            bundle = verify(ROOT)
            print(f"Archive {bundle.version}, {bundle.size / 1024**2:.0f} MiB installed.")
            free = shutil.disk_usage(self.store if self.store.exists() else self.home).free
            require(data and bundle.revision in data["releases"] or free > bundle.size + 128 * 1024**2,
                    "Not enough space for another release")
        else:
            print("Running from source. Install from the extracted Linux preview.")
        self.check_destination(data)
        if not data:
            self.away()
        cfg = self.conf / "shell.json"
        if not cfg.is_file() or cfg.is_symlink():
            print("Nonstandard shell settings. The dock may remain visible.")
        error = graphics_problem()
        require(not error, error)
        print("Vulkan exposes Wayland surfaces. Rendering and session behavior are tested on entry.")


def main(argv=None):
    parser = argparse.ArgumentParser(prog="arda",
        description="Arda · an immersive Middle-earth desktop environment for Omarchy, built on Westlands")
    parser.add_argument("--version", action="version", version=(ROOT / "VERSION").read_text().strip())
    cmds = parser.add_subparsers(dest="command", required=True)
    for name, desc in {
        "verify": "check every file in the extracted preview",
        "doctor": "check local prerequisites and ownership without changing settings",
        "install": "install or update while on another theme",
        "enter": "select Lord Of The Rings through Omarchy",
        "leave": "return to the theme used before entering",
        "status": "show the current and rollback revision",
        "rollback": "swap the two latest versions while on another theme",
        "repair": "recover an interrupted release switch or pending bar restoration",
        "uninstall": "remove verified preview files and preserve personal settings",
    }.items():
        cmds.add_parser(name, help=desc)
    cmds.add_parser("menu", help="opt in to the illustrated Omarchy menu").add_argument(
        "action", choices=("on", "check", "off"))
    cmds.add_parser("codex", help="manage optional passive events, reviewed separately").add_argument(
        "action", choices=("stage", "check", "unstage"))
    args = parser.parse_args(argv)
    cmd = args.command
    if cmd == "verify":
        bundle = verify(ROOT)
        print(f"Verified {len(bundle.files)} files for Arda {bundle.version} ({bundle.revision}).")
        return
    release = verify(ROOT) if cmd == "install" else None
    account = Installation()
    with account.guard(theme_lock=cmd in ("install", "rollback", "uninstall", "repair")):
        if cmd == "repair":
            account.repair()
            return
        require(not exists(account.journal), "Run ./arda repair to finish a prior change")
        data = account.info()
        if cmd == "install":
            account.deploy(data, release)
        elif cmd in ("status", "doctor"):
            account.report(data, cmd == "doctor")
        elif cmd == "enter":
            account.switch_on(data)
        elif cmd == "leave":
            account.switch_off(data)
        elif cmd == "rollback":
            account.rollback(data)
        elif cmd == "uninstall":
            account.uninstall(data)
        else:
            account.extra(data, cmd, args.action)


def cli():
    try:
        main()
    except BlockingIOError:
        sys.exit("Omarchy or Arda is busy. Try again after the theme switch.")
    except subprocess.CalledProcessError as exc:
        sys.exit(f"Arda — {Path(exc.cmd[0]).name} failed (exit {exc.returncode}). "
                 "Check your Omarchy session.")
    except (Problem, OSError, TypeError, KeyError, ValueError, subprocess.SubprocessError) as exc:
        sys.exit(f"Arda — {exc}")

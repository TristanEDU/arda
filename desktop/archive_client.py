#!/usr/bin/python3 -I
"""Use the illustrated Files build only in its matching Arda release.

The installed launcher stays authoritative on package upgrades, missing
resources, ordinary sessions, custom launchers and every earlier release.
"""
from hashlib import file_digest
import os
from pathlib import Path
import re
from shutil import which
from stat import S_ISREG
import sys

RELEASE=Path(__file__).resolve().parents[1]
PACKAGED="9bc579a2c4aa7faca4bf10b1c4903a5b4050f4784c627024603bae1daca99c12"
BUILT="062d1d65bbd47eb81075b7aba3114c7f843af4d70732a077c5008bfc2589b81c"
LAUNCHERS={
    "omarchy-launch-files":"427071fd3404de2cc36e0087496da1f222872714c9de0470c5591098cc9c39c9",
    "omarchy-launch-files-cwd":"41a337a28ba7a7c010c18313d3193c668428de1f62225f2591d1b782e5acee75",
}
ART={
    "archive-door.png":"c271512e02c614531d841f58e3487e228ebecda95c2f62935564975fa2550880",
    "holdings.png":"840d87d476e7618ffdcc157e21e81208ca6c2d418a0d1452cd45235ddfaf9715",
}

def matches(path,digest):
    info=path.lstat()
    if not S_ISREG(info.st_mode) or info.st_mode&0o022 or info.st_size>24*1024**2:
        return False
    with path.open('rb') as f:
        return file_digest(f,"sha256").hexdigest()==digest

def complete(release):
    return all(matches(release/"art"/name,digest) for name,digest in ART.items())

def variant(directory):
    # Validate before copying to the otherwise immutable release.
    client=directory/"folio"
    return (os.access(client,os.X_OK) and matches(client,BUILT)
            and matches(Path("/usr/bin/folio"),PACKAGED)
            and Path("/var/lib/pacman/local/qt6-base-6.12.1-1/desc").is_file()
            and Path("/var/lib/pacman/local/qt6-declarative-6.12.1-1/desc").is_file())

def packaged_launcher(name):
    # Omarchy prepends its own bin directory in some login shells. Recognize
    # only the packaged alias pointing back to the exact, checked command.
    installed=Path("/usr/bin")/name
    alias=Path("/usr/share/omarchy/bin")/name
    found=which(name)
    if found!=str(installed) and not (found==str(alias) and alias.resolve(strict=True)==installed):
        return False
    return matches(installed,LAUNCHERS[name])

def program(launcher=None):
    try:
        home=Path.home()
        state=home/".local/state/omarchy"
        desk=state/"westlands"
        if RELEASE.parent != home/".local/share/westlands/releases" or not re.fullmatch("[0-9a-f]{40}",RELEASE.name):
            return "folio"
        if ((desk/"plain").exists() or (desk/"active").resolve(strict=True)!=RELEASE
            or (state/"current/theme.name").read_bytes().strip()!=b"lord-of-the-rings"
            or (RELEASE/"revision").read_text().strip()!=RELEASE.name
            or which("folio")!="/usr/bin/folio"):
            return "folio"
        if launcher and not packaged_launcher(launcher):
            return "folio"
        if variant(RELEASE/"runtime") and complete(RELEASE):
            return str(RELEASE/"runtime/folio")
    except (OSError,ValueError,RuntimeError):
        pass
    return "folio"

def launch(cwd):
    # Match Omarchy's own two launchers. Resolve the working directory in
    # the launching session before focus changes. Paths stay single arguments.
    launcher="omarchy-launch-files-cwd" if cwd else "omarchy-launch-files"
    name=program(launcher)
    if name!="folio":
        args=["setsid","uwsm-app","--",name]
        if cwd:
            import subprocess
            try:
                where=subprocess.check_output(["omarchy-cmd-terminal-cwd"],timeout=2).rstrip(b"\n")
                args.append(os.fsdecode(where))
            except (OSError,subprocess.SubprocessError):
                return os.execlp(launcher,launcher)
        os.execvp(args[0],args)
    os.execlp(launcher,launcher)

if __name__=="__main__":
    if sys.argv[1:] in (["files"],["files-cwd"]):
        launch(sys.argv[1]=="files-cwd")
    elif sys.argv[1:]==["--verify"]:
        sys.exit(0 if variant(RELEASE/"runtime/files") and complete(RELEASE) else 1)
    else:
        sys.exit(2)

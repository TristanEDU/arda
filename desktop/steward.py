#!/usr/bin/python3 -I
"""Short, local snapshots for the open household book. Never read credentials."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

PROFILE_NAMES = {"power-saver":"Power saver", "balanced":"Balanced", "performance":"Performance"}
LINK_TYPES = {"802-11-wireless":"Wi-Fi", "wifi":"Wi-Fi", "802-3-ethernet":"Ethernet",
              "ethernet":"Ethernet", "wireguard":"WireGuard", "vpn":"VPN", "gsm":"Mobile"}
UUID = re.compile(r"[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}")

def read(path):
    try:
        return Path(path).read_text().strip()
    except (OSError, UnicodeError):
        return ""

def value(path):
    text = read(path)
    return int(text) if text.isdigit() else None

def ask(*cmd, wait=2.5):
    try:
        out = subprocess.run(cmd, check=True, timeout=wait, stdout=subprocess.PIPE,
                             stdin=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                             env={**os.environ, "LC_ALL":"C.UTF-8"})
    except (OSError, subprocess.SubprocessError):
        return None
    return out.stdout.decode("utf-8","replace").strip()

def unquote(s):
    return re.sub(r"\\(.)", r"\1", s)

def connections(text):
    for line in (text or "").splitlines():
        # UUID, type and interface name precede the only free-form field.
        parts = line.split(":",3)
        if len(parts) != 4:
            continue
        uuid, kind, device, name = parts
        if not UUID.fullmatch(uuid) or kind not in LINK_TYPES:
            continue
        yield {"id":uuid, "name":unquote(name)[:96], "type":LINK_TYPES[kind],
               "active":bool(device and device!="--")}

def network():
    states = ask("nmcli","-t","-f","STATE,CONNECTIVITY,WIFI","general","status")
    raw = ask("nmcli","-t","-e","yes","-f","UUID,TYPE,DEVICE,NAME","connection","show")
    state, reach, wifi = ((states or "").split(":")+["","",""])[:3]
    profiles = sorted(connections(raw), key=lambda a:(not a["active"],a["name"].casefold()))
    return {"ok":states is not None, "summary":state, "access":reach,
            "wifi":wifi if wifi in ("enabled","disabled") else "",
            "profiles":profiles, "canList":raw is not None}

def profiles(text):
    return [m for m in re.findall(r"^\s*\*?\s*([a-z-]+):", text or "", re.M) if m in PROFILE_NAMES]

def power():
    active = ask("powerprofilesctl","get")
    names = profiles(ask("powerprofilesctl","list")) if active else []
    supply = Path("/sys/class/power_supply")
    cells = []
    for path in sorted(supply.glob("BAT*")):
        cap = value(path/"capacity")
        if cap is None:
            continue
        current = value(path/"power_now")
        energy = value(path/"energy_now")
        state = read(path/"status")
        cell = {"charge":cap,"state":state or "Unknown"}
        if current and energy and state=="Discharging":
            minutes = round(60*energy/current)
            if 0<minutes<1440:
                cell["minutes"] = minutes
        cells.append(cell)
    return {"ok":bool(active or cells), "profiles":[{"id":n,"name":PROFILE_NAMES[n]} for n in names],
            "current":active if active in PROFILE_NAMES else "", "cells":cells}

def temperature():
    # Prefer a CPU package over a platform sensor or a drive.
    for folder in Path("/sys/class/hwmon").glob("hwmon*"):
        if read(folder/"name") not in ("k10temp","coretemp","cpu_thermal","zenpower"):
            continue
        for path in sorted(folder.glob("temp*_input")):
            n = value(path)
            if n is not None and 0<n<130000:
                return round(n/1000)
    return None

def monitor():
    values = [int(x) for x in read("/proc/stat").partition("\n")[0].split()[1:9] if x.isdigit()]
    memory = {k:int(v) for k,v in re.findall(r"^(MemAvailable|MemTotal|SwapTotal|SwapFree):\s+(\d+)",
                                             read("/proc/meminfo"),re.M)}
    gpu = None
    for item in Path("/sys/class/drm").glob("card[0-9]*/device/gpu_busy_percent"):
        n = value(item)
        if n is not None and n<=100:
            gpu = max(gpu or 0,n)
    storage = shutil.disk_usage(Path.home())
    return {"ok":True, "ticks":sum(values), "rest":sum(values[3:5]),
            "cores":os.cpu_count(), "load":round(os.getloadavg()[0],2),
            "temperature":temperature(),"gpu":gpu,"memory":memory,
            "free":storage.free, "capacity":storage.total}

def perform(page, verb, target):
    # Recheck the original state at selection time. A missing network or a
    # stale menu must never toggle another connection or choose a new profile.
    if page=="power" and verb=="select" and target in PROFILE_NAMES:
        options = power()
        if target not in {item["id"] for item in options["profiles"]}:
            return False
        if options["current"]==target:
            return True
        return ask("powerprofilesctl","set",target,wait=7.) is not None and power()["current"]==target
    if page!="network":
        return False
    if verb=="wifi" and target in ("on","off"):
        state = network()["wifi"]
        if state=="":return False
        if (state=="enabled")==(target=="on"):return True
        return ask("nmcli","-w","7","radio","wifi",target,wait=9.) is not None
    if verb not in ("up","down") or not UUID.fullmatch(target):
        return False
    record = next((p for p in network()["profiles"] if p["id"]==target),None)
    if not record:
        return False
    if record["active"]==(verb=="up"):
        return True
    return ask("nmcli","-w","14","connection",verb,"uuid",target,wait=16.) is not None

def main(argv):
    if len(argv) not in (1,3) or argv[0] not in ("monitor","network","power"):
        return 2
    page = argv[0]
    output = {}
    if len(argv)==3:
        output["changed"] = perform(*argv)
    output["page"] = page
    output.update({"network":network,"power":power,"monitor":monitor}[page]())
    print(json.dumps(output,ensure_ascii=False))
    return 0

if __name__=="__main__":
    sys.exit(main(sys.argv[1:]))

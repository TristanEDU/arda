"""Project local Omarchy status into small, non-identifying values for the room."""
import json
import os
import sys
import re
import shutil
import time
from datetime import datetime
from pathlib import Path

AGENTS = {
    "codex": "Codex", "grok": "Grok", "claude": "Claude",
    "opencode": "OpenCode", "copilot": "Copilot", "cursor": "Cursor",
    "agy": "Antigravity", "gemini": "Gemini", "kimi": "Kimi",
    "qwen": "Qwen", "pi": "Pi", "hermes": "Hermes", "muse": "Muse",
    "grokbot": "Grok Bot", "vibe": "Vibe", "devin": "Devin",
}


# Grok's CLI and Grok Bot have distinct quotas and windows. Never guess one
# from the other's usage. A busy terminal need not be running a task.
PROGRAM = {"grokbot": "grok-bot", "cursor": "cursor-agent"}
IDENTITY = {PROGRAM.get(k, k): k for k in AGENTS}


def identify(pids, proc=Path("/proc")):
    """Resolve only the children of the dedicated agent terminals we were given."""
    found = {}
    for pid in pids[:96]:
        if not re.fullmatch(r"[1-9][0-9]{0,7}", pid):
            continue
        owner = proc / pid
        try:
            if owner.stat().st_uid != os.getuid():
                continue
            children = set()
            for task in (owner / "task").glob("*/children"):
                children.update(read(task).split())
            matches = {}
            for child in sorted(children)[:64]:
                if not child.isdigit():
                    continue
                record = proc / child
                name = read(record / "comm")
                if name in IDENTITY and record.stat().st_uid == os.getuid():
                    matches[child] = IDENTITY[name]
            if len(matches) == 1:
                child, agent = next(iter(matches.items()))
                found[pid] = {"id": agent, "worker": int(child)}
                # /proc/pid/stat field 22 is the start tick. Ignore the comm
                # field completely, including embedded spaces and parentheses.
                fields = read(proc / child / "stat").rsplit(")", 1)[-1].split()
                if len(fields) > 19 and fields[19].isdigit() and int(fields[19]) > 0:
                    found[pid]["birth"] = fields[19]
        except OSError:
            continue
    return found


def percentage(record, now):
    if record.get("limitsStale"):
        return -1
    highest = -1
    limits = record.get("limits")
    if not isinstance(limits, list):
        return -1
    for limit in limits:
        if not isinstance(limit, dict):
            continue
        try:
            used = float(limit["percent"])
            raw = limit.get("resetsAt") or 0
            if isinstance(raw, str) and "T" in raw:
                reset = datetime.fromisoformat(raw).timestamp()
            else:
                reset = float(raw)
            if reset > 10**11:
                reset /= 1000
            if (reset and reset <= now) or not 0 <= used <= 1:
                continue
            highest = max(highest, round(used * 100))
        except (OSError, ValueError, TypeError, OverflowError, KeyError):
            continue
    return highest


def records(directory, now):
    for path in sorted(directory.glob("*.json")):
        try:
            if path.is_symlink() or not path.is_file() or path.stat().st_size > 2**20:
                continue
            record = json.loads(path.read_bytes())
            if not isinstance(record, dict):
                continue
            stale = now - path.stat().st_mtime > 86400
            yield path.stem, record, -1 if stale else percentage(record, now)
        except (OSError, ValueError, TypeError, RecursionError):
            continue


def peak(directory, now):
    return max((pct for _, _, pct in records(directory, now)), default=-1)


def agents(directory, now, extra=()):
    # Never forward account ids, model history, titles, email, or prompt text.
    result = []
    for key, record, pct in records(directory, now):
        if key not in AGENTS or not any(record.get(field) for field in
                                        ("ready", "hasLocalStats", "limits", "tierLabel", "accounts")):
            continue
        result.append({"id": key, "label": AGENTS[key], "used": pct,
                       "installed": bool(shutil.which(PROGRAM.get(key, key)))})
    for key in sorted(set(extra) & set(AGENTS) - {r["id"] for r in result}):
        result.append({"id": key, "label": AGENTS[key], "used": -1,
                       "installed": bool(shutil.which(PROGRAM.get(key, key)))})
    return result


def read(path, default=""):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return default


def meter():
    supply = Path("/sys/class/power_supply")
    battery = next(supply.glob("BAT*"), None)
    capacity = read(battery / "capacity") if battery else ""
    stats = read("/proc/stat").splitlines()[0].split()[1:9]
    total = sum(map(int, stats))
    idle = int(stats[3]) + int(stats[4])
    memory = dict(re.findall(r"(MemAvailable|MemTotal):\s+(\d+)", read("/proc/meminfo")))
    ram = int(memory.get("MemTotal", 0))
    available = int(memory.get("MemAvailable", 0))
    return {
        "battery": int(capacity) if capacity.isdigit() else -1,
        "onBattery": bool(battery and read(battery / "status") == "Discharging"),
        "link": any(read(p) == "up" for p in Path("/sys/class/net").glob("*/operstate") if p.parent.name != "lo"),
        "ram": round(100 * (ram - available) / ram) if ram else -1,
        "ticks": total, "idle": idle,
    }


if __name__ == "__main__":
    base = Path.home() / ".local/state/omarchy/agents/usage"
    owners = identify(sys.argv[1:])
    known = {x["id"] for x in owners.values()} | {k for k in sys.argv[1:] if k in AGENTS}
    print(json.dumps({"agents": agents(base, time.time(), known), "owners": owners,
                      **meter()}, separators=(",", ":")))

"""The Book of Days uses Omarchy's own session timers. Only explicit saves
reach the reminder command. A preview never reads or writes personal data.
"""
import datetime
import json
import math
import re
import subprocess
import sys
import time

DURATION = re.compile(r"(?:(\d{1,6})\s*h\s*)?(?:(\d{1,8})\s*m)?")
CLOCK = re.compile(r"(\d{1,2})(?::(\d{2}))?\s*([ap]m)?")


def plan(day, when, now):
    """Local wall time or an elapsed interval. Native timers tick in minutes."""
    value = when.lower().strip()
    elapsed = DURATION.fullmatch(value)
    if (elapsed and value) or re.fullmatch(r"\d{1,8}", value):
        if elapsed:
            hours, minutes = elapsed.groups()
            delay = int(hours or 0) * 60 + int(minutes or 0)
        else:
            delay = int(value)
        if delay < 1:
            return {"error": "Use at least one minute."}
        return {"minutes": delay, "due": now + delay * 60, "relative": True}
    wall = CLOCK.fullmatch(value)
    if not wall:
        return {"error": "Try 15m, 1h 30m or 9:30 pm."}
    hour, minute, suffix = wall.groups()
    hour = int(hour)
    m = int(minute or 0)
    if (not suffix and minute is None) or m > 59 or hour > 23 or (suffix and hour not in range(1, 13)):
        return {"error": "Please check the clock time."}
    if suffix:
        hour = hour % 12 + (12 if suffix == "pm" else 0)
    target = datetime.date.fromisoformat(day)
    fields = (target.year, target.month, target.day, hour, m, 0)
    choices = set()
    for dst in (-1, 0, 1):
        stamp = int(time.mktime((*fields, -1, -1, dst)))
        if time.localtime(stamp)[:6] == fields:
            choices.add(stamp)
    if not choices:
        return {"error": "The clocks skip this time. Choose another."}
    future = sorted(t for t in choices if t > now)
    if not future:
        return {"error": "Pick a later time or a different day."}
    target = future[0]
    delay = math.ceil((target - now) / 60)
    return {"minutes": delay, "due": now + delay * 60, "relative": False,
            "zone": time.strftime("%Z", time.localtime(target)) if len(choices) > 1 else ""}


def active():
    # No labels, file paths, or notification contents are needed for steam.
    result = subprocess.run(["systemctl", "--user", "list-timers", "--all", "--output=json",
                             "omarchy-reminder-*.timer"], check=True, capture_output=True, timeout=2)
    now = int(time.time())
    due = {}
    for item in json.loads(result.stdout):
        name = item.get("unit", "")
        if not re.fullmatch(r"omarchy-reminder-\d+m-\d+\.timer", name):
            continue
        if isinstance(item.get("next"), (float, int)):
            when = int(item["next"] // 1000000)
            if when > now:
                due[name] = when
    return due


def respond(data):
    now = int(time.time())
    if data == "steam":
        return {"seconds": max(0, min(active().values(), default=now) - now)}
    plan_time = plan(data["day"], data["when"], now)
    if "error" in plan_time or data["action"] == "preview":
        return plan_time
    if data["action"] != "save":
        return {"error": "Unknown action."}
    message = data["label"].strip()
    if not message or len(message) > 160 or any(ord(letter) < 32 for letter in message):
        return {"error": "Write a short message on one line."}
    if not plan_time["relative"] and data["due"] // 60 != plan_time["due"] // 60:
        return {"error": "The time has changed. Check the day again."}
    delay = plan_time["minutes"]
    previous = active()
    # The stock script names units by duration and second, writing its label
    # before systemd accepts a unit. Never overwrite a still-pending label.
    if f"omarchy-reminder-{delay}m-{int(time.time())}.timer" in previous:
        return {"error": "Wait a moment before setting another."}
    try:
        subprocess.run(["omarchy-reminder", str(delay), message], timeout=6,
                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired):
        pass
    # The notification step can fail even when the timer was installed.
    # Never retry a mutation after a timeout or ambiguous result.
    after = active()
    additions = [after[name] for name in after.keys() - previous.keys()
                 if name.startswith(f"omarchy-reminder-{delay}m-") and abs(after[name] - plan_time["due"]) < 15]
    if len(additions) != 1:
        return {"error": "Unconfirmed. Check the book before retrying.", "uncertain": True}
    return {"saved": True, "due": additions[0]}


if __name__ == "__main__":
    try:
        request = "steam" if sys.argv[1:] == ["steam"] else json.loads(sys.stdin.buffer.readline(8192))
        result = respond(request)
    except (ValueError, TypeError, IndexError, KeyError, AttributeError, OSError,
            OverflowError, subprocess.SubprocessError):
        result = {"error": "Reminders unavailable. Check the book."}
    print(json.dumps(result))

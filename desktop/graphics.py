"""Check Vulkan window system support without connecting to a compositor.

Use a short-lived process. No graphics library is loaded by the manager or
held across a fork by the desktop adapter.
"""

from ctypes import CDLL, POINTER, Structure, byref, c_char, c_char_p, c_int32, c_uint32
from pathlib import Path
import subprocess
import sys

REQUIRED = {b"VK_KHR_surface", b"VK_KHR_wayland_surface"}
VK_INCOMPLETE = 5


class Extension(Structure):
    _fields_ = [("extensionName", c_char * 256), ("specVersion", c_uint32)]


def check(query):
    for attempt in range(3):
        count = c_uint32()
        if query(None, byref(count), None) or count.value > 4096:
            raise ValueError("Cannot enumerate Vulkan extensions")
        values = (Extension * count.value)()
        result = query(None, byref(count), values)
        if result == VK_INCOMPLETE:
            continue
        if result or count.value > len(values):
            raise ValueError("Cannot read Vulkan extensions")
        names = {values[i].extensionName for i in range(count.value)}
        missing = REQUIRED - names
        if missing:
            raise ValueError("Missing Vulkan support for Wayland — " +
                             ", ".join(sorted(name.decode() for name in missing)))
        return
    raise ValueError("Vulkan driver list changed. Retry after graphics setup finishes.")


def problem():
    try:
        result = subprocess.run([sys.executable, "-IB", Path(__file__).resolve()],
                                capture_output=True, timeout=6)
    except (OSError, subprocess.TimeoutExpired):
        return "The Vulkan driver check did not finish. Check the graphics setup."
    if not result.returncode:
        return ""
    # Avoid forwarding any unrelated driver environment or path diagnostics.
    for line in reversed(result.stderr.decode(errors="replace").splitlines()):
        if line.startswith("ERROR: ") and "Vulkan" in line:
            return line[7:][:260]
    return "The Vulkan driver check failed. Check the graphics setup."


def main():
    query = CDLL("libvulkan.so.1").vkEnumerateInstanceExtensionProperties
    query.argtypes = [c_char_p, POINTER(c_uint32), POINTER(Extension)]
    query.restype = c_int32
    check(query)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, AttributeError) as exc:
        print(f"ERROR: {exc}. Check the Vulkan driver for your GPU.", file=sys.stderr)
        sys.exit(2)

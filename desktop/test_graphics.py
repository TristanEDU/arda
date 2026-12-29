"""The Vulkan loader probe never needs an actual device for these tests."""
from ctypes import sizeof
import subprocess
import unittest
from unittest.mock import patch

import graphics


def extensions(names, change=False):
    def query(layer, count, items):
        assert layer is None
        if items is None:
            count._obj.value = len(names)
            return 0
        if change:
            return graphics.VK_INCOMPLETE
        for item, name in zip(items, names):
            item.extensionName = name
        return 0
    return query


class GraphicsTests(unittest.TestCase):
    def test_surface_contract(self):
        self.assertEqual(sizeof(graphics.Extension), 260)
        graphics.check(extensions([*graphics.REQUIRED, b"VK_EXT_other"]))
        for names in ([], [b"VK_KHR_surface"], [b"VK_KHR_wayland_surface"]):
            with self.assertRaisesRegex(ValueError, "Missing Vulkan"):
                graphics.check(extensions(names))

    def test_loader_failure_or_unstable_list(self):
        for query in (lambda *_: -1, extensions(graphics.REQUIRED, change=True)):
            with self.assertRaises(ValueError):
                graphics.check(query)

    def test_timeout_and_driver_diagnostics(self):
        with patch("graphics.subprocess.run", side_effect=subprocess.TimeoutExpired("probe", 6)):
            self.assertIn("Vulkan", graphics.problem())
        for code, message, expected in (
                (1, b"driver private data", "Vulkan driver check failed"),
                (2, b"driver private data\nERROR: Missing Vulkan support for Wayland", "Missing Vulkan"),
                (0, b"driver private data", "")):
            with patch("graphics.subprocess.run",
                       return_value=subprocess.CompletedProcess(["probe"], code, stderr=message)):
                result = graphics.problem()
                self.assertNotIn("private data", result)
                if code:
                    self.assertIn(expected, result)
                else:
                    self.assertEqual(result, "")

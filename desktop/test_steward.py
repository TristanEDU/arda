import unittest
from unittest.mock import patch
import steward


class Steward(unittest.TestCase):
    identifier = "919ec7eb-9871-4b53-b6ec-734e565102ce"

    def test_network_escapes_and_kinds(self):
        raw = self.identifier + r":802-11-wireless:wlan0:Loch\: wood\\west" + "\n"
        raw += self.identifier + ":wireguard::Second\n"
        raw += self.identifier + ":unknown:device:Hidden\n"
        raw += "bad:802-11-wireless:device:No id\n"
        items = list(steward.connections(raw))
        self.assertEqual([r["name"] for r in items], [r"Loch: wood\west","Second"])
        self.assertEqual([r["active"] for r in items], [True,False])
        self.assertEqual(set(items[0]), {"id","name","type","active"})

    def test_no_command_with_stale_or_invalid_targets(self):
        with patch.object(steward,"network",return_value={"profiles":[],"wifi":""}), \
             patch.object(steward,"ask") as command:
            self.assertFalse(steward.perform("network","up", self.identifier))
            self.assertFalse(steward.perform("network","up", "-a"))
            self.assertFalse(steward.perform("network","wifi", "off"))
            self.assertFalse(steward.perform("power","select", "unavailable"))
            self.assertFalse(steward.perform("monitor","stop", "1"))
            command.assert_not_called()

    def test_nmcli_arguments(self):
        item = {"id":self.identifier,"active":True,"name":"\n--danger\n"}
        with patch.object(steward,"network",return_value={"profiles":[item],"wifi":"enabled"}), \
             patch.object(steward,"ask",return_value="") as command:
            self.assertTrue(steward.perform("network","up",self.identifier))
            command.assert_not_called()
            self.assertTrue(steward.perform("network","down",self.identifier))
            command.assert_called_once_with("nmcli","-w","14","connection","down","uuid",self.identifier,wait=16.)

    def test_unavailable(self):
        with patch.object(steward,"ask",return_value=None):
            record=steward.network()
            self.assertFalse(record["ok"])
            self.assertFalse(record["profiles"])
            self.assertEqual(record["wifi"], "")
            self.assertFalse(steward.perform("power","select","balanced"))

    def test_profiles(self):
        text="  performance:\n    CpuDriver: yes\n* balanced:\n    PlatformDriver: no\n    new-mode:\n  power-saver:"
        self.assertEqual(steward.profiles(text), ["performance","balanced","power-saver"])

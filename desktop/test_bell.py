from unittest import TestCase, mock
import os
import time
import json

import bell


class Book(TestCase):
    def setUp(self):
        self.old = os.environ.get("TZ")
        os.environ["TZ"] = "America/Los_Angeles"
        time.tzset()
        self.start = int(time.mktime((2026, 3, 8, 1, 40, 41, 6, 67, -1)))

    def tearDown(self):
        if self.old is not None:
            os.environ["TZ"] = self.old
        else:
            os.environ.pop("TZ", None)
        time.tzset()

    def test_clock(self):
        def today(value):
            return bell.plan("2026-03-08", value, self.start)
        for value in ["1:40", "1:15am", "2:50 am", "02:00", "24:00", "13pm", "0pm", "03:80",
                      "0", "", "4:2", "0h 0m", "1e2", "5m & echo", "-6h"]:
            self.assertIn("error", today(value), value)
        self.assertEqual(today("03:00")["minutes"], 20)
        self.assertEqual(today("03:00")["due"], self.start + 1200)
        self.assertEqual(today("12 pm")["minutes"], 560)
        self.assertEqual(bell.plan("2026-03-09", "12am", self.start)["minutes"], 1280)

    def test_durations_start_now(self):
        for term, delay in [("15", 15), ("3m", 3), (" 3 H  8M", 188), ("1h", 60), ("9h10m", 550)]:
            self.assertEqual(bell.plan("2030-11-09", term, self.start),
                             {"minutes": delay, "due": self.start + delay * 60, "relative": True})

    def test_fall_back(self):
        first = int(time.mktime((2026, 11, 1, 1, 30, 0, 6, 305, 1)))
        for now, zone, eta in [(first-1200, "PDT", first), (first+60, "PST", first+3600)]:
            p = bell.plan("2026-11-01", "1:30 Am", now)
            self.assertEqual(p["zone"], zone)
            self.assertEqual(p["due"], eta)

    @mock.patch("bell.time.time", return_value=1800000000)
    @mock.patch("bell.subprocess.run")
    def test_metadata(self, run, clock):
        run.return_value.stdout = json.dumps([
            {"unit": "omarchy-reminder-15m-1800000000.timer", "next": 1800000900000000},
            {"unit": "omarchy-reminder-9m-1799999999.timer", "next": 1800000539000000},
            {"unit": "omarchy-reminder-9m-1.timer", "next": None},
            {"unit": "other.timer", "next": 1800000010000000},
            {"unit": "omarchy-reminder-3m-1.timer", "next": 1100000010000000}])
        self.assertEqual(bell.respond("steam"), {"seconds": 539})

    @mock.patch("bell.time.time", return_value=1800000000)
    @mock.patch("bell.active")
    @mock.patch("bell.subprocess.run")
    def test_without_duplicate(self, run, active, clock):
        data = dict(action="preview", day="2026-03-08", when="15m")
        self.assertEqual(bell.respond(data)["minutes"], 15)
        data.update(action="save", label=" ")
        self.assertIn("error", bell.respond(data))
        data.update(label="Open 'pages' $(whoami)")
        unit = {"omarchy-reminder-15m-1800000000.timer": 1800000900}
        active.side_effect = [unit, {}, {}, {}, unit]
        self.assertIn("error", bell.respond(data))
        run.assert_not_called()
        self.assertTrue(bell.respond(data)["uncertain"])
        self.assertEqual(run.call_count, 1)
        self.assertTrue(bell.respond(data)["saved"])
        self.assertEqual(run.call_args.args[0], ["omarchy-reminder", "15", data["label"]])

"""Guard the links, license boundary and executable names people depend on."""

import hashlib
from pathlib import Path
import re
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]


class PublicationTests(unittest.TestCase):
    def test_same_installer_in_documentation_and_help(self):
        manager = ROOT / "arda"
        version = (ROOT / "VERSION").read_text().strip()
        actual = subprocess.check_output([manager, "--version"], text=True).strip()
        self.assertEqual(actual, version)
        help_text = subprocess.check_output([manager, "--help"], text=True)
        self.assertIn("usage: arda ", help_text)
        self.assertIn("Middle-earth", help_text)
        self.assertFalse((ROOT / "westlands").exists())
        for doc in (*ROOT.glob("*.md"), *(ROOT / "docs").glob("*.md")):
            text = doc.read_text()
            self.assertNotIn("./westlands ", text, doc.name)
            for action in re.findall(r"\./arda ([a-z]+)", text):
                self.assertRegex(help_text, rf"(?m)^\s+{action}\s+")

    def test_tagged_downloads(self):
        readme = (ROOT / "README.md").read_text()
        version = (ROOT / "VERSION").read_text().strip()
        urls = re.findall(r"https://github.com/TristanEDU/arda/releases/([^)]+)", readme)
        self.assertSetEqual(set(urls), {
            f"tag/v{version}", f"download/v{version}/SHA256SUMS",
            f"download/v{version}/arda-{version}-linux-x86_64.tar.zst",
        })

    def test_creative_license_and_credit(self):
        self.assertIn("TristanEDU", (ROOT / "LICENSE").read_text())
        terms = (ROOT / "ASSETS.md").read_text()
        self.assertIn("CC BY-NC 4.0", terms)
        self.assertIn("https://creativecommons.org/licenses/by-nc/4.0/", terms)
        # Verbatim copy of https://creativecommons.org/licenses/by-nc/4.0/legalcode.txt
        raw = (ROOT / "licenses/CC-BY-NC-4.0.txt").read_bytes()
        self.assertEqual(hashlib.sha256(raw).hexdigest(),
                         "41003d4a74749c0220e33dd415042164b5a1093ed401f36277234f772d22d3d0")

    def test_third_party_art_is_accounted_for(self):
        notice = (ROOT / "NOTICE.md").read_text()
        records = {row.split("  ", 1)[1] for row in (ROOT / "media.sha256").read_text().splitlines()}
        objects = {Path(p).stem for p in records if p.startswith("study/heritage/")}
        self.assertTrue(objects)
        self.assertSetEqual(objects, set(re.findall(r"metmuseum\.org/art/collection/search/(\d+)", notice)))
        materials = set(re.findall(r"polyhaven\.com/a/([\w-]+)", notice))
        props = {p.split("/")[2] for p in records if p.startswith("study/props/")}
        self.assertTrue(props)
        self.assertFalse(props - materials)
        maps = {Path(p).stem for p in records if re.fullmatch(r"study/[^/]+\.jpg", p)}
        for item in maps:
            self.assertTrue(any(item == name or item.startswith(name + "_") for name in materials), item)
        for name in materials - props:
            self.assertTrue(any(item == name or item.startswith(name + "_") for item in maps), name)

    def test_screenshots_have_descriptions(self):
        for doc in (ROOT / "README.md", ROOT / "docs/guide.md"):
            images = re.findall(r"!\[([^]]*)\]\(([^)]+)\)", doc.read_text())
            self.assertTrue(images)
            for alt, link in images:
                self.assertTrue(alt.strip())
                self.assertTrue((doc.parent / link).is_file())

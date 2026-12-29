"""Keep the source checkout and extracted preview self-contained."""
from pathlib import Path
import re
import runpy
import unittest

ROOT = Path(__file__).resolve().parents[1]
builder = runpy.run_path(str(ROOT / "tools/release"))


class DocumentationTests(unittest.TestCase):
    def test_local_links_in_code_and_bundle(self):
        for document in (*ROOT.glob("*.md"), *(ROOT / "docs").glob("*.md")):
            links = re.findall(r"\]\(([^)]+)\)", document.read_text())
            for link in links:
                if link.startswith("https://"):
                    continue
                with self.subTest(source=document.name, target=link):
                    name, _, anchor = link.partition("#")
                    path = (document.parent / name).resolve() if name else document
                    self.assertTrue(path.is_relative_to(ROOT) and path.is_file())
                    if anchor:
                        headings = re.findall(r"^#{1,6} (.+)$", path.read_text(), re.M)
                        self.assertIn(anchor, [h.lower().replace(" ", "-") for h in headings])

    def test_archive_name_and_preview_version(self):
        version = (ROOT / "VERSION").read_text().strip()
        name = f"arda-{version}-linux-x86_64"
        self.assertIn(f"v{version}", (ROOT / "README.md").read_text())
        self.assertIn(name + ".tar.zst", (ROOT / "README.md").read_text())
        self.assertIn(name, (ROOT / "docs/build.md").read_text())
        self.assertIn("## " + version, (ROOT / "CHANGELOG.md").read_text())

    def test_pinned_art_and_import_declarations_agree(self):
        locks = builder["locked_files"](ROOT)
        self.assertTrue(builder["BINARIES"] <= locks.keys())
        imported = {p for p in locks if p.startswith("study/.godot/imported/")}
        required = set()
        for declaration in (ROOT / "study").rglob("*.import"):
            source = declaration.with_suffix("").relative_to(ROOT).as_posix()
            self.assertIn(source, locks)
            paths = re.findall('^dest_files=\\["res://([^"]+)"\\]$', declaration.read_text(), re.M)
            self.assertEqual(len(paths), 1, source)
            required.add("study/" + paths[0])
        self.assertTrue(imported)
        self.assertSetEqual(imported, required)

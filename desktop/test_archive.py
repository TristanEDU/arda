import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import archive


class Archives(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.base = Path(directory.name)
        self.home = self.base / "home"
        self.work = self.home / "Work"
        self.work.mkdir(parents=True)
        self.draft = self.work / "a strange #name; and a dash-.md"
        self.draft.write_text("<b>Not a tag</b>\nA note for the keeper.")
        self.book = archive.Volume(self.home)

    def run_action(self, action="refresh", key=None, name=""):
        return self.book.perform(dict(action=action, key=key, name=name))

    def open_work(self):
        return self.run_action("place", name="Work")["rows"]

    def test_reachable_shelves_only(self):
        self.assertEqual(archive.shelf_mask(self.home), 1)
        (self.home / "Downloads").symlink_to(self.base)
        (self.home / "Documents").mkdir()
        (self.home / "Music").touch()
        (self.home / "Pictures").mkdir()
        self.assertEqual(archive.shelf_mask(self.home), 13)
        other = archive.Volume(self.home)
        self.assertEqual(list(other.places), ["Home","Work","Documents","Pictures"])
        (self.home / "Pictures").rmdir()
        (self.home / "Pictures").symlink_to(self.work)
        self.assertRaises(archive.Changed, other.perform, dict(action="place", name="Pictures"))
        self.assertRaises(archive.Changed, other.perform, dict(action="place", name="../other"))
        self.assertEqual(archive.shelf_mask(self.home), 5)
        self.assertEqual(other.perform({"action":"refresh"})["places"], ["Home","Work","Documents"])
        (self.home / "Pictures").unlink()
        (self.home / "Pictures").mkdir()
        self.assertEqual(other.perform({"action":"refresh"})["places"][-1], "Pictures")

    def test_empty_and_clipped_text(self):
        k = self.open_work()[0]["key"]
        self.assertEqual(self.run_action("preview",k)["text"],self.draft.read_text())
        self.draft.write_text("♪"*46000)
        self.assertRaises(archive.Changed, self.run_action, "preview", k)
        k = self.open_work()[0]["key"]
        result = self.run_action("preview",k)
        self.assertTrue(result["shortened"])
        self.assertEqual(result["text"],"♪"*archive.PASSAGE)
        self.draft.write_bytes(b"")
        self.assertEqual(self.run_action("preview",self.open_work()[0]["key"])["text"],"Empty document")

    @patch("archive.spawn")
    def test_stale_and_unusual_names(self, launch):
        launch.return_value = {"opened":True}
        key = self.open_work()[0]["key"]
        self.run_action("open",key)
        launch.assert_called_once_with("xdg-open",self.draft.as_uri())
        launch.reset_mock()
        self.run_action("refresh")
        self.assertRaises(archive.Changed,self.run_action,"open",key)
        key = self.open_work()[0]["key"]
        self.draft.chmod(0o755)
        self.assertRaises(archive.Changed,self.run_action,"open",key)
        self.assertIn("error",self.run_action("open",self.open_work()[0]["key"]))
        launch.assert_not_called()

    def test_links_special_and_encoded(self):
        (self.work/"other").symlink_to(self.base)
        (self.work/"foreign").symlink_to(self.draft)
        os.mkfifo(self.work/"pipe")
        (self.work/"x\ny\u202e.txt").write_bytes(b"a\0b")
        for row in self.open_work():
            self.assertNotIn("\n",row["name"])
            self.assertNotIn("\u202e",row["name"])
            if row["name"]!=self.draft.name:
                self.assertIn("error",self.run_action("preview",row["key"]))
        self.assertEqual(len(self.run_action("search",name="strange")["rows"]),1)

    def test_substituted_parent(self):
        key = self.open_work()[0]["key"]
        altered = self.base/"shifted"
        self.work.rename(altered)
        self.work.symlink_to(altered)
        self.assertRaises(archive.Changed,self.run_action,"preview",key)
        self.assertRaises(archive.Changed,self.run_action,"refresh")

    def test_filter_and_bounds(self):
        (self.home/".winter").write_text("winter")
        self.assertEqual(len(self.run_action()["rows"]),1)
        self.assertTrue(self.run_action("up")["top"])
        self.assertEqual(len(self.run_action("hidden")["rows"]),2)
        self.assertEqual(len(self.run_action("search",name="STRANGE")["rows"]),1)
        with patch("archive.LIMIT",1):
            self.assertTrue(self.run_action()["limited"])
        self.assertRaises(archive.Changed,self.run_action,"place",name="..")
        self.assertRaises(archive.Changed,self.book.browse,self.base,False)

    def test_keep_across_visits_without_automatic_history(self):
        key = self.open_work()[0]["key"]
        self.run_action("preview",key)
        path=self.book.satchel.path
        self.assertFalse(path.exists())
        self.assertEqual(self.run_action("keep",key)["count"],1)
        self.assertEqual(self.run_action("keep",key)["count"],1)
        self.assertEqual(path.stat().st_mode & 0o777,0o600)
        self.assertNotIn("keeper",path.read_text())
        self.assertNotIn(str(self.home),path.read_text())
        self.book = archive.Volume(self.home)
        saved = self.run_action("satchel")
        self.assertTrue(saved["packed"])
        self.assertEqual(saved["rows"][0]["parent"],"~/Work")
        self.assertTrue(saved["rows"][0]["kept"])
        item=saved["rows"][0]["key"]
        self.assertIn("keeper",self.run_action("preview",item)["text"])
        self.assertTrue(self.open_work()[0]["kept"])
        self.assertRaises(archive.Changed,self.run_action,"release",item)
        self.assertEqual(self.run_action("release",self.open_work()[0]["key"])["count"],0)
        self.assertTrue(self.draft.is_file())

    def test_missing_shortcut_and_changed_rows(self):
        self.run_action("keep",self.open_work()[0]["key"])
        old=self.run_action("satchel")["rows"][0]["key"]
        self.draft.write_text("changed")
        self.assertRaises(archive.Changed,self.run_action,"preview",old)
        self.draft.unlink()
        item=self.run_action("refresh")["rows"][0]
        self.assertTrue(item["missing"])
        self.assertRaises(archive.Changed,self.run_action,"open",item["key"])
        self.assertEqual(self.run_action("release",item["key"])["rows"],[])

    def test_no_links_or_other_homes(self):
        link = self.work/"side"
        link.symlink_to(self.draft)
        chosen=next(row for row in self.open_work() if row["name"]=="side")
        self.assertIn("error",self.run_action("keep",chosen["key"]))
        self.run_action("keep",self.open_work()[0]["key"])
        other = self.base/"other"
        self.work.rename(other)
        self.work.symlink_to(other)
        lost=self.run_action("satchel")["rows"][0]
        self.assertTrue(lost["missing"])
        self.assertRaises(archive.Changed,self.run_action,"preview",lost["key"])
        self.assertRaises(archive.Unavailable,self.book.satchel.change,other,True)
        self.run_action("release",lost["key"])
        self.assertTrue((other/self.draft.name).exists())

    def test_invalid_store_can_still_browse(self):
        self.run_action("keep",self.open_work()[0]["key"])
        path=self.book.satchel.path
        for invalid in ["broken", '{"version":1,"keep":["../outside"]}',
                        '{"version":1,"keep":["/other"]}', '{"version":1,"keep":["."]}']:
            path.write_text(invalid)
            self.assertRaises(archive.Unavailable,self.run_action,"satchel")
            key=self.open_work()[0]["key"]
            self.assertRaises(archive.Unavailable,self.run_action,"keep",key)
            self.assertEqual(path.read_text(),invalid)
        path.unlink()
        path.symlink_to(self.draft)
        self.assertRaises(archive.Unavailable,self.run_action,"satchel")
        self.assertEqual(len(self.open_work()),1)

    @patch("archive.spawn")
    def test_pinned_folders_and_identical_filenames(self, launch):
        one=self.work/"One"
        two=self.work/"Two"
        for d in one,two:
            d.mkdir()
            (d/"Sheet.txt").write_text(d.name)
        row=self.open_work()[0]
        self.run_action("keep",row["key"])
        rows=self.run_action("search",name="Sheet.txt")["rows"]
        for f in rows:
            self.run_action("keep",f["key"])
        saved=self.run_action("satchel")
        self.assertEqual(len(saved["rows"]),3)
        self.assertEqual(len({f["parent"] for f in saved["rows"]}),3)
        for f in saved["rows"][:2]:
            body=self.run_action("preview",f["key"])["text"]
            self.assertEqual(f["parent"],"~/Work/"+body)
            self.run_action("original",f["key"])
            launch.assert_called_with("uwsm-app","--","folio",(self.work/body).as_uri())
        self.assertEqual(self.run_action("open",saved["rows"][2]["key"])["caption"],row["name"])
        self.assertEqual(self.run_action("satchel")["count"],3)
        self.assertFalse(self.run_action("shelf")["packed"])

    def test_two_readers_merge_and_respect_bounds(self):
        first = self.open_work()[0]
        other = archive.Volume(self.home)
        second=other.perform({"action":"refresh"})["rows"][0]
        self.run_action("keep",first["key"])
        with patch("satchel.CAPACITY",1):
            self.assertRaises(OverflowError,other.perform,{"action":"keep","key":second["key"]})
        other.perform({"action":"keep","key":second["key"]})
        self.assertEqual(self.run_action("satchel")["count"],2)
        other.perform({"action":"release","key":second["key"]})
        self.assertEqual(self.run_action("satchel")["count"],1)
        self.assertTrue(self.draft.exists())

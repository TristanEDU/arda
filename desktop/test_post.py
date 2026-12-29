import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import post


class Paper(unittest.TestCase):
    def setUp(self):
        self.home=tempfile.TemporaryDirectory()
        self.addCleanup(self.home.cleanup)
        self.root=Path(self.home.name)
        self.path=self.root/"history.json"
        with_history=patch.object(post,"PATH",self.path)
        with_images=patch.object(post,"IMAGES",self.root/"images")
        for modifier in [with_history,with_images]:
            modifier.start()
            self.addCleanup(modifier.stop)
        post.IMAGES.mkdir()

    def save(self,items):
        self.path.write_text(json.dumps(items))

    def first(self):
        return post.memory("list","")["rows"][0]

    def test_full_text_and_no_command_line_copy(self):
        text="Long text\n"+"⟡"*2700
        self.save([{"type":"text","text":text}])
        item=self.first()
        self.assertEqual(len(item["body"]),post.PREVIEW)
        self.assertEqual(item["length"],len(text))
        with patch.object(post.subprocess,"run") as run:
            self.assertTrue(post.memory("copy",item["key"])["copied"])
            self.assertEqual(run.call_args.args[0],["wl-copy","--type","text/plain;charset=utf-8"])
            self.assertEqual(run.call_args.kwargs["input"],text.encode())

    def test_older_selection_does_not_copy_replacement(self):
        self.save(["a","b"])
        item=self.first()
        self.path.rename(self.root/"old")
        self.save(["x","y"])
        with patch.object(post.subprocess,"run") as run:
            with self.assertRaises(post.Stale):
                post.memory("copy",item["key"])
            run.assert_not_called()

    def test_image_sources_scoped_to_the_saved_snapshot(self):
        for name in (post.IMAGES/("a"*64+".png"),self.root/"image.png"):
            if name.parent==post.IMAGES:
                name.symlink_to(self.root/"no")
            self.save([{"type":"image","path":str(name),"mime":"image/png"}])
            with self.assertRaises((OSError,post.Stale)):
                post.memory("image",self.first()["key"])

    def test_image_replacement(self):
        file=post.IMAGES/("c"*64+".png")
        file.write_bytes(b"example")
        self.save([{"type":"image","path":str(file),"mime":"image/png","inode":"12"}])
        with self.assertRaises(post.Stale):
            post.memory("image",self.first()["key"])

    def test_messages_have_no_external_actions_or_image_paths(self):
        source=[{"key":"923-3-319","summary":"Letter","url":"Private URL","image":"Private image","timestamp":4321},
                {"key":"925-1-920","transient":True,"summary":"Secret"}]
        with patch.object(post,"service",return_value=json.dumps(source)) as ipc:
            result=post.letters("list","")["rows"]
            self.assertEqual(len(result),1)
            self.assertNotIn("Private",str(result))
            ipc.assert_called_once_with("historyJson")

    def test_only_fixed_history_actions(self):
        with patch.object(post,"service") as ipc:
            for method,param in (("invoke","app --exec"),("remove","-q"),("clear",""),("dnd","toggle")):
                with self.assertRaises(post.Stale):
                    post.letters(method,param)
            ipc.assert_not_called()

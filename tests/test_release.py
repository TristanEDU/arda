"""Exercise installer ownership and recovery in a disposable HOME."""
import fcntl
import json
import os
import shutil
import subprocess as sp
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from preview import bundle, install

A, B, C = (letter * 40 for letter in "abc")
OLD = "everforest"


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name)
        self.home = self.folder / "test user"
        self.rt = self.folder / "run"
        self.rt.mkdir(mode=0o700)
        self.home.mkdir(mode=0o700)
        self.enterContext(patch.dict(os.environ, {
            "HOME": str(self.home), "PATH": "/usr/bin", "XDG_RUNTIME_DIR": str(self.rt),
            "DBUS_SESSION_BUS_ADDRESS": f"unix:path={self.rt}/no-bus"
        }, clear=True))
        self.enterContext(patch.object(install, "compatible", return_value="4.6.1-1"))
        self.manager = m = install.Installation()
        m.conf.mkdir(parents=True)
        self.name = m.state / "current/theme.name"
        self.name.parent.mkdir(parents=True)
        self.name.write_text(OLD + "\n")
        self.original = os.urandom(16)
        (m.conf / "untouched").write_bytes(self.original)
        self.a = self.preview(A, "0.1.0-preview.1")

    def preview(self, rev, version):
        root = self.folder / rev
        root.mkdir()
        for name in bundle.ESSENTIAL:
            p = root / name
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(name + "\n")
            if name in ("arda", "runtime/godot", "runtime/bin/arda", "theme/75-westlands",
                        "theme/westlands"):
                p.chmod(0o755)
        (root / "revision").write_text(rev + "\n")
        (root / "VERSION").write_text(version + "\n")
        bundle.write_inventory(root)
        return bundle.verify(root)

    def tearDown(self):
        self.assertEqual((self.manager.conf / "untouched").read_bytes(), self.original)

    def deploy(self, version=None):
        m = self.manager
        with m.guard(True):
            m.deploy(m.info(), version or self.a)

    def test_first_install_repeat_upgrade_rollback_remove(self):
        m = self.manager
        self.deploy()
        self.deploy()
        self.assertEqual(self.name.read_text().strip(), OLD)
        self.assertEqual((m.active / "revision").read_text().strip(), A)
        self.assertEqual((m.theme / "westlands").read_bytes(), (self.a.root / "theme/westlands").read_bytes())
        self.assertTrue(m.hook.is_file())
        self.assertIsNone(m.info()["previous"])
        self.deploy(self.preview(B, "0.1.0-preview.2"))
        self.assertEqual(m.info()["previous"], A)
        self.assertEqual((m.active / "revision").read_text().strip(), B)
        m.rollback(m.info())
        self.assertEqual(m.info()["current"], A)
        self.assertEqual(m.info()["previous"], B)
        kept = m.state / "westlands-satchel.json"
        kept.write_text("user bookmarks")
        other = m.releases / C
        other.mkdir()
        m.uninstall(m.info())
        self.assertEqual(kept.read_text(), "user bookmarks")
        for p in (m.active, m.hook, m.theme, m.releases / A, m.releases / B):
            self.assertFalse(install.exists(p))
        self.assertTrue(other.is_dir())
        self.assertIsNone(m.info())
        self.deploy()
        self.assertTrue(m.theme.is_dir())

    def test_arda_manager_survives_removal_of_download(self):
        self.deploy()
        m = self.manager
        # The installed copy must be independent of the extraction directory.
        self.a.root.rename(self.folder / "moved-download")
        self.assertTrue(os.access(m.active / "arda", os.X_OK))
        self.assertTrue(os.access(m.theme / "westlands", os.X_OK))
        self.assertEqual(m.installed(m.info()).revision, A)
        self.assertEqual((m.active / "arda").read_bytes(), b"arda\n")
        m.uninstall(m.info())

    def test_rebuilt_inventory_cannot_omit_media_license(self):
        root = self.a.root
        (root / "licenses/CC-BY-NC-4.0.txt").unlink()
        (root / bundle.MANIFEST).unlink()
        bundle.write_inventory(root)
        with self.assertRaisesRegex(bundle.Problem, "Incomplete preview manifest"):
            bundle.verify(root)

    def test_group_writable_umask_restored_and_installation_private(self):
        m = self.manager
        mask = os.umask(0o002)
        try:
            self.deploy()
            self.assertEqual(os.umask(0o002), 0o002)
        finally:
            os.umask(mask)
        m.paths()
        m.installed(m.info())
        for path in (m.store, m.releases, m.index, m.active / "MANIFEST.json"):
            self.assertFalse(path.stat().st_mode & 0o077, path)

    def test_preexisting_config_preserved(self):
        m = self.manager
        for path in (m.theme, m.hook, m.active, m.desk / "before", m.conf / "backgrounds" / install.SLUG):
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"mine")
            with self.assertRaises(bundle.Problem):
                self.deploy()
            self.assertEqual(path.read_bytes(), b"mine")
            path.unlink()
        m.theme.symlink_to(self.folder / "missing")
        with self.assertRaises(bundle.Problem):
            self.deploy()
        self.assertTrue(m.theme.is_symlink())

    def test_foreign_parent(self):
        m = self.manager
        m.theme.parent.symlink_to(self.folder)
        with self.assertRaises(bundle.Problem):
            self.deploy()
        self.assertFalse((self.folder / install.SLUG).exists())

    def test_untrusted_state_and_nonstandard_paths(self):
        m = self.manager
        self.name.write_text("../../other")
        with self.assertRaises(bundle.Problem):
            self.deploy()
        self.name.write_text(OLD)
        with patch.dict(os.environ, XDG_DATA_HOME=str(self.folder)):
            with self.assertRaises(bundle.Problem):
                self.deploy()
        self.deploy()
        bad = m.info()
        bad["current"] = "../outside"
        install.atom(m.index, bad)
        with self.assertRaises(bundle.Problem):
            m.info()

    def test_theme_switch_in_progress(self):
        with (self.rt / "omarchy-theme-set.lock").open("w") as other:
            fcntl.flock(other, fcntl.LOCK_EX)
            with self.assertRaises(BlockingIOError):
                self.deploy()
        self.assertFalse(self.manager.active.exists())

    def test_edit_detection_protects_installed_files(self):
        m = self.manager
        self.deploy()
        (m.theme / "colors.toml").write_text("new colors")
        with self.assertRaises(bundle.Problem):
            m.uninstall(m.info())
        with self.assertRaises(bundle.Problem):
            self.deploy(self.preview(B, "0.2.0"))
        self.assertEqual((m.theme / "colors.toml").read_text(), "new colors")

    def test_archive_rejects_changes_extra_links_and_modes(self):
        root = self.a.root
        for path in ("extra", "theme/extra"):
            (root / path).touch()
            with self.assertRaises(bundle.Problem):
                bundle.verify(root)
            (root / path).unlink()
        os.link(root / "arda", self.folder / "hardlink")
        with self.assertRaises(bundle.Problem):
            bundle.verify(root)
        (self.folder / "hardlink").unlink()
        (root / "theme/fake").symlink_to(self.rt)
        with self.assertRaises(bundle.Problem):
            bundle.verify(root)
        (root / "theme/fake").unlink()
        (root / "arda").chmod(0o644)
        with self.assertRaises(bundle.Problem):
            bundle.verify(root)
        (root / "arda").chmod(0o755)
        (root / "desktop/layer.py").write_text("malformed")
        with self.assertRaises(bundle.Problem):
            bundle.verify(root)

    def test_corrupt_staging_copy(self):
        (self.a.root / "theme/colors.toml").write_bytes(b"changed")
        with self.assertRaises(bundle.Problem):
            self.deploy()
        self.assertIsNone(self.manager.info())
        self.assertFalse(self.manager.theme.exists())

    def test_modified_managed_link(self):
        m = self.manager
        self.deploy()
        m.hook.unlink()
        m.hook.symlink_to(self.name)
        with self.assertRaises(bundle.Problem):
            m.uninstall(m.info())
        self.assertEqual(os.readlink(m.hook), str(self.name))

    def test_never_switch_under_current_theme(self):
        self.deploy()
        self.name.write_text(install.SLUG)
        m = self.manager
        with self.assertRaises(bundle.Problem):
            m.uninstall(m.info())
        with self.assertRaises(bundle.Problem):
            self.deploy(self.preview(B, "0.2.0"))
        self.assertEqual(m.info()["current"], A)

    def test_power_loss_during_install_and_removal(self):
        m = self.manager
        self.deploy()
        saved = m.info()
        install.atom(m.journal, {"format": install.KEY, "before": saved, "after": None})
        m.hook.unlink()
        m.repair()
        m.check_links(saved)
        self.assertFalse(m.journal.exists())
        install.atom(m.journal, {"format": install.KEY, "before": None, "after": saved})
        m.index.unlink()
        m.repair()
        m.check_links(None)
        self.assertFalse(m.journal.exists())
        self.deploy()
        m.check_links(saved)

    def test_write_failure_restores_previous_version(self):
        m = self.manager
        self.deploy()
        real = install.atom

        def fail(path, obj):
            if path == m.index:
                raise OSError("no space")
            return real(path, obj)

        with patch.object(install, "atom", side_effect=fail):
            with self.assertRaises(OSError):
                self.deploy(self.preview(B, "0.2.0"))
        self.assertEqual(m.info()["current"], A)
        self.assertEqual(m.active.resolve(), m.releases / A)
        self.assertFalse((m.releases / B).exists())
        self.assertFalse(m.journal.exists())

    def test_missing_lock_service_does_not_select(self):
        m = self.manager
        self.deploy()
        for locked in ("true", "", "unknown"):
            with patch.dict(os.environ, WAYLAND_DISPLAY="test", HYPRLAND_INSTANCE_SIGNATURE="test"), \
                    patch.object(install, "run", return_value=locked), \
                    patch.object(m, "switch") as switch:
                with self.assertRaises(bundle.Problem):
                    m.switch_on(m.info())
                switch.assert_not_called()
        self.assertEqual(self.name.read_text().strip(), OLD)

    def test_failed_activation_restores_old_theme(self):
        self.deploy()
        m = self.manager

        def change(theme):
            self.name.write_text(theme)

        with patch.object(m, "unlocked"), patch.object(m, "switch", side_effect=change), \
                patch.object(install, "run", side_effect=["", "broken config"]):
            with self.assertRaises(bundle.Problem):
                m.switch_on(m.info())
        self.assertEqual(self.name.read_text(), OLD)

    def test_open_client_prevents_removal_without_killing(self):
        m = self.manager
        self.deploy()
        saved = m.info()
        exe = m.active / "runtime/godot"
        shutil.copyfile("/usr/bin/sleep", exe)
        client = sp.Popen([exe, "15"], env={"PATH": "/usr/bin"})
        try:
            with self.assertRaises(bundle.Problem):
                m.wait_for_clients(saved, timeout=0)
            with patch.object(m, "wait_for_clients", side_effect=bundle.Problem("in use")):
                with self.assertRaises(bundle.Problem):
                    m.transaction(saved, None)
            self.assertEqual(m.info(), saved)
            m.check_links(saved)
            self.assertIsNone(client.poll())
        finally:
            client.terminate()
            client.wait(timeout=3)
        m.wait_for_clients(saved, timeout=0)

    def test_removal_after_a_real_background_change(self):
        m = self.manager
        memory = m.state / "theme-backgrounds" / install.SLUG
        memory.parent.mkdir()
        self.deploy()
        memory.write_text(str(m.state / "current/theme/backgrounds/0-study.jpg") + "\n")
        m.uninstall(m.info())
        self.assertFalse(memory.exists())
        self.deploy()
        memory.write_text(str(m.releases / A / "theme/backgrounds/2-shire.jpg") + "\n")
        m.uninstall(m.info())
        self.assertFalse(memory.exists())

    def test_user_background_survives_and_blocks_fresh_claim(self):
        m = self.manager
        memory = m.state / "theme-backgrounds" / install.SLUG
        memory.parent.mkdir()
        self.deploy()
        memory.write_text(str(self.folder / "1-rivendell.jpg"))
        m.uninstall(m.info())
        self.assertEqual(memory.read_text(), str(self.folder / "1-rivendell.jpg"))
        with self.assertRaises(bundle.Problem):
            self.deploy()

    def test_existing_menu_is_never_adopted(self):
        m = self.manager
        menu = m.conf / "plugins/westlands.gate"
        menu.mkdir(parents=True)
        with self.assertRaises(bundle.Problem):
            self.deploy()
        self.assertTrue(menu.is_dir())
        self.assertIsNone(m.info())

    def test_detach_optional_components_before_updating(self):
        m = self.manager
        other = self.preview(B, "0.2.0")
        self.deploy()
        menu = m.conf / "plugins/westlands.gate"
        menu.mkdir(parents=True)
        self.deploy()  # Verifying an unchanged version remains possible.
        with self.assertRaises(bundle.Problem):
            self.deploy(other)
        self.assertEqual(m.info()["current"], A)
        menu.rmdir()
        self.deploy(other)
        target = self.home / ".codex/hooks.json"
        target.parent.mkdir()
        target.write_text('{"hooks": {"Stop": [{"hooks":[]}]}}')
        (m.store / "signals").mkdir()
        m.rollback(m.info())
        target.write_text('{"hooks":{"Stop":[".local/share/westlands/signals/current"]}}')
        with self.assertRaises(bundle.Problem):
            m.rollback(m.info())
        with self.assertRaises(bundle.Problem):
            m.uninstall(m.info())
        self.assertEqual(m.info()["current"], A)

    def test_optional_components_are_explicit(self):
        m = self.manager
        self.deploy()
        self.assertFalse((self.home / ".codex").exists())
        self.assertFalse((m.conf / "plugins").exists())
        (m.conf / "plugins/westlands.gate").mkdir(parents=True)
        with self.assertRaises(bundle.Problem):
            m.uninstall(m.info())
        self.assertTrue(m.active.is_dir())

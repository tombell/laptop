"""Exercise the Linux file replacement path without privilege escalation."""

import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

INSTALL = """
source common/bootstrap.sh
source linux/shared/config.sh
sudo() {
    case "$1" in
        tee)
            if [[ $FAIL == write ]]; then
                printf partial > "$2"
                return 23
            fi
            ;;
        mv|ln)
            [[ $FAIL != rename ]] || return 24
            # BSD mv and ln lack GNU -T. Test destinations are files.
            if [[ $OSTYPE == darwin* ]]; then
                local tool=$1
                shift 2
                command "$tool" "$@"
                return
            fi
            ;;
    esac
    command "$@"
}
install_config "$1" "$2"
"""


class ConfigTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.directory = Path(tmp.name) / "config dir"
        self.directory.mkdir()
        self.dest = self.directory / "example.network"
        self.dest.write_text("original")
        self.original = self.dest.stat()
        self.content = "[Match]\nType=ether\n[Network]\nDHCP=yes\n"

    def install(self, policy="replace", fail="", status=0):
        result = subprocess.run(
            ["bash", "-c", INSTALL, "test", str(self.dest), policy],
            input=self.content, env=dict(os.environ, FAIL=fail),
            cwd=ROOT, text=True, capture_output=True,
        )
        self.assertEqual(result.returncode, status, result.stderr)
        self.assertEqual(list(self.directory.iterdir()), [self.dest])

    def assert_original(self):
        self.assertEqual(self.dest.read_text(), "original")
        self.assertEqual(self.dest.stat().st_ino, self.original.st_ino)

    def test_replace_publishes_complete_file(self):
        with self.dest.open() as old:
            self.install()
            self.assertEqual(old.read(), "original")
        self.assertEqual(self.dest.read_text(), self.content)
        self.assertEqual(self.dest.stat().st_mode & 0o777, 0o644)

    def test_write_and_rename_failures_preserve_original(self):
        for fail, status in (("write", 23), ("rename", 24)):
            with self.subTest(fail=fail):
                self.install(fail=fail, status=status)
                self.assert_original()

    def test_invalid_input_preserves_original(self):
        for content in ("", "[Match]\nType=ether\n"):
            with self.subTest(content=content):
                self.content = content
                self.install(status=1)
                self.assert_original()

    def test_create_only_preserves_existing_files_and_symlinks(self):
        self.install("create")
        self.assert_original()
        self.dest.unlink()
        self.dest.symlink_to("missing")
        self.install("create")
        self.assertTrue(self.dest.is_symlink())
        self.dest.unlink()
        self.install("create")
        self.assertEqual(self.dest.read_text(), self.content)

    def test_executable_permissions(self):
        self.dest.unlink()
        self.dest = self.directory / "export"
        self.install("executable")
        self.assertEqual(self.dest.stat().st_mode & 0o777, 0o700)

    def test_failed_limine_generator_never_starts_installation(self):
        script = """
            source common/bootstrap.sh
            setup_laptop_root
            source linux/arch/bootloader.sh
            broken_writer() { echo partial; return 1; }
            sudo() { touch "$HOME/installed"; }
            configure_limine_config broken_writer uuid
        """
        result = subprocess.run(
            ["bash", "-c", script], env=dict(os.environ, HOME=str(self.directory)),
            cwd=ROOT, text=True, capture_output=True,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Could not generate Limine configuration", result.stderr)
        self.assertFalse((self.directory / "installed").exists())

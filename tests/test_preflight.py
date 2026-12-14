import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class PreflightTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name) / "home"
        self.bin = self.home / ".local/bin"
        self.bin.mkdir(parents=True)
        for tool in ("bash", "dirname", "cat", "id"):
            (self.bin / tool).symlink_to(shutil.which(tool))
        self.stub("uname", 'case "$1" in -s) echo Darwin ;; -m) echo arm64 ;; esac')
        self.stub("brew", "exit 99")

    def stub(self, tool, body="exit 0"):
        script = self.bin / tool
        script.write_text("#!/bin/sh\n" + body + "\n")
        script.chmod(0o755)

    def check(self, args, status=0):
        result = subprocess.run(
            ["./setup", "preflight", *args.split()], cwd=ROOT,
            env={"HOME": str(self.home), "PATH": str(self.bin)},
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, status, result.stdout + result.stderr)
        if not status:
            self.assertIn("Preflight passed", result.stdout)
        return result.stderr

    def test_invalid_arguments(self):
        for args in ("", "arch os", "arch user extra", "backups mythra",
                     "macos unknown", "debian rpi extra", "packages",
                     "packages macos unknown", "packages arch pyra",
                     "packages debian rpi extra"):
            with self.subTest(args=args):
                self.assertIn("Usage:", self.check(args, 2))

    @unittest.skipIf(os.geteuid() == 0, "Setup requires a regular user")
    def test_wrong_platform(self):
        for args in ("arch os macbook", "arch os thinkpad", "arch user", "debian rpi",
                     "packages arch thinkpad", "packages debian rpi"):
            with self.subTest(args=args):
                self.assertIn("Arch Linux" if "arch" in args else "Debian",
                              self.check(args, 1))

    @unittest.skipIf(os.geteuid() == 0, "Setup requires a regular user")
    def test_mac_preflight_without_provisioning(self):
        for tool in ("curl", "git", "scutil", "dscl", "chsh"):
            self.stub(tool, "exit 99")
        self.stub("sudo", 'test "$*" = -v')
        self.stub("xcode-select", 'test "$*" = -p')
        self.check("macos pyra")
        self.assertFalse((self.home / ".config").exists())
        self.assertFalse((self.home / ".dotfiles").exists())
        self.assertFalse((self.home / ".rcrc").is_symlink())
        profiles = self.home / ".dotfiles/.rcm"
        profiles.mkdir(parents=True)
        self.assertIn("Missing rcm profile", self.check("macos pyra", 1))
        (profiles / "pyra").touch()
        config = self.home / ".rcrc"
        config.symlink_to(profiles / "pyra")
        self.check("macos pyra")
        config.unlink()
        config.write_text("custom")
        self.assertIn("already exists", self.check("macos pyra", 1))
        self.assertEqual(config.read_text(), "custom")
        config.unlink()
        self.stub("sudo", "exit 1")
        self.assertIn("sudo access", self.check("macos pyra", 1))

    @unittest.skipIf(os.geteuid() == 0, "Setup requires a regular user")
    def test_backup_checks_do_not_fetch_secrets_or_load_jobs(self):
        for tool in ("restic", "plutil", "ssh", "ssh-keygen", "ssh-keyscan"):
            self.stub(tool, "exit 99")
        self.stub("launchctl", 'test "$1" = print')
        self.assertIn("Missing pyra-backup", self.check("backups pyra", 1))
        self.stub("pyra-backup", "exit 99")
        self.assertIn("op is required", self.check("backups pyra", 1))
        self.stub("op", "exit 99")
        self.check("backups pyra")
        self.assertFalse((self.home / ".config").exists())
        self.assertFalse((self.home / "Library").exists())

    @unittest.skipIf(os.geteuid() == 0, "Setup requires a regular user")
    def test_packages_only_uses_the_requested_role_without_saving_it(self):
        self.stub("brew", 'echo "$HOMEBREW_LAPTOP_MACHINE $*" >> "$HOME/calls"')
        saved = self.home / ".config/laptop/machine"
        saved.parent.mkdir(parents=True)
        saved.write_text("mini\n")
        calls = self.home / "calls"
        for host, role in (("pyra", "personal"), ("mythra", "personal"), ("brighid", "mini")):
            with self.subTest(host=host):
                self.check(f"packages macos {host}")
                self.assertFalse(calls.exists())
                subprocess.run(
                    ["./setup", "packages", "macos", host], cwd=ROOT, check=True,
                    env={"HOME": str(self.home), "PATH": str(self.bin)},
                    capture_output=True,
                )
                self.assertEqual(calls.read_text(), f"{role} bundle --file {ROOT}/macos/Brewfile\n")
                calls.unlink()
                self.assertEqual(saved.read_text(), "mini\n")
                self.assertFalse((self.home / ".dotfiles").exists())

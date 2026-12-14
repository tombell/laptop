import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class DoctorTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name) / "test home"
        self.bin = self.home / "bin"
        self.bin.mkdir(parents=True)
        for tool in "bash dirname id grep tr env cat sed sort comm".split():
            (self.bin / tool).symlink_to(shutil.which(tool))
        self.stub("uname", "echo Darwin")
        self.stub("scutil", "echo Pyra")
        self.stub("dscl", "echo 'UserShell: /opt/homebrew/bin/fish'")
        self.stub("brew", 'test "$1 $2" = "bundle check"')
        self.stub("mise", 'test "$*" = "ls --missing --offline"')
        self.stub("launchctl", 'test "$1" = print')
        (self.home / ".config/laptop").mkdir(parents=True)
        (self.home / ".config/laptop/machine").write_text("personal\n")
        agents = self.home / "Library/LaunchAgents"
        agents.mkdir(parents=True)
        for label in ("local.pyra-backup", "local.pyra-backup-t5"):
            (agents / f"{label}.plist").touch()
        ssh = self.home / ".ssh"
        ssh.mkdir(mode=0o700)
        for key, mode in (("Personal", 0o600), ("Personal.pub", 0o644)):
            (ssh / key).write_text("fixture")
            (ssh / key).chmod(mode)
        self.profile("pyra")

    def stub(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body + "\n")
        path.chmod(0o755)

    def profile(self, name):
        path = self.home / ".dotfiles/.rcm" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.touch()
        config = self.home / ".rcrc"
        config.unlink(missing_ok=True)
        config.symlink_to(path)

    def doctor(self, *args, status=0, linux=False):
        # Give simulated platforms the stat syntax used on this runner.
        stat = self.bin / "stat"
        stat.unlink(missing_ok=True)
        if linux == (os.uname().sysname == "Linux"):
            stat.symlink_to(shutil.which("stat"))
        else:
            flags = "-f %Lp" if linux else "-c %a"
            self.stub("stat", f'exec {shutil.which("stat")} {flags} "$3"')
        result = subprocess.run(
            ["./setup", "doctor", *args], cwd=ROOT, capture_output=True, text=True,
            env={"HOME": str(self.home), "PATH": str(self.bin)},
        )
        self.assertEqual(result.returncode, status, result.stdout + result.stderr)
        return result.stdout

    def test_mac_auto_detection_and_multiple_failures(self):
        self.assertIn("0 failed", self.doctor())
        key = self.home / ".ssh/Personal"
        key.chmod(0o644)
        self.stub("launchctl", "exit 1")
        self.stub("mise", "echo missing")
        output = self.doctor(status=1)
        self.assertIn("4 failed", output)
        self.assertIn("FAIL  Personal private key", output)
        self.assertIn("FAIL  local.pyra-backup LaunchAgent loaded", output)
        self.assertEqual(key.stat().st_mode & 0o777, 0o644)

    def test_mythra_has_no_backup_jobs(self):
        self.profile("mythra")
        self.stub("scutil", "echo Mythra")
        self.assertNotIn("LaunchAgent", self.doctor("mythra"))

    def test_arch_packages_and_services(self):
        self.profile("arch")
        self.stub("uname", "echo Linux")
        self.stub("getent", "echo 'test:x:1:1::/home/test:/usr/bin/fish'")
        self.stub("systemctl", 'case "$1" in --user|is-enabled) exit 0 ;; *) exit 1 ;; esac')
        self.stub("pacman", 'test "$1" = -Qq && echo linux')
        output = self.doctor("macbook", status=1, linux=True)
        self.assertIn("linux-t2", output)
        self.assertIn("PASS  T2 fan control enabled", output)
        self.assertIn("1 failed", output)

    def test_pi_excludes_desktop_and_key_checks(self):
        self.profile("rpi")
        self.stub("uname", "echo Linux")
        self.stub("getent", "echo 'pi:x:1:1::/home/pi:/usr/bin/fish'")
        self.stub("dpkg-query", "echo installed")
        self.stub("systemctl", "exit 1")
        output = self.doctor("rpi", status=1, linux=True)
        self.assertIn("FAIL  Pi-hole export timer active", output)
        self.assertNotIn("Personal", output)
        self.assertNotIn("Mise", output)

    def test_usage(self):
        self.doctor("unknown", status=2)
        self.doctor("pyra", "extra", status=2)

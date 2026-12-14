"""Run the real Bash entry points with a disposable home and restricted PATH."""

import os
import plistlib
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class SetupTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name) / "test home"
        self.bin = self.home / ".local/bin"
        self.bin.mkdir(parents=True)
        self.calls = self.home / "calls"
        self.calls.touch()
        for name in ("bash cat chmod cmp dirname id ln mkdir mktemp mv rm sed sort").split():
            (self.bin / name).symlink_to(shutil.which(name))

    def stub(self, name, body="exit 0"):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body + "\n")
        path.chmod(0o755)

    def shell(self, script, *args, status=0):
        result = subprocess.run(
            ["bash", "-c", "source common/bootstrap.sh; setup_laptop_root; " + script,
             "test", *args],
            cwd=ROOT, capture_output=True, text=True,
            env={"HOME": str(self.home), "PATH": str(self.bin), "LC_ALL": "C"},
        )
        if status is None:
            self.assertGreater(result.returncode, 0, result.stdout + result.stderr)
        else:
            self.assertEqual(result.returncode, status, result.stdout + result.stderr)
        return result.stdout

    def test_invalid_profiles_exit_with_usage(self):
        for args in ("arch os unknown", "arch user extra", "macos unknown",
                     "backups mythra", "debian rpi extra"):
            with self.subTest(args=args):
                self.shell('./setup "$@"', *args.split(), status=2)

    def test_package_lists_merge_and_strip_comments(self):
        first, second = self.home / "first", self.home / "second"
        first.write_text("  git  # tools\n\n # comment\nbat\n")
        second.write_text("git\n fish\t\n")
        self.assertEqual(self.shell('read_package_list "$@"', first, second),
                         "bat\nfish\ngit\n")
        self.shell('read_package_list "$@"', first, self.home / "missing", status=None)

    def test_dotfiles_keep_existing_profile_and_reject_conflicts(self):
        self.stub("rcup", 'echo "$RCRC $*" >> "$HOME/calls"')
        self.stub("bat")
        profiles = self.home / ".dotfiles/.rcm"
        profiles.mkdir(parents=True)
        for name in ("rpi", "arch"):
            (profiles / name).touch()
        script = 'source common/rcm.sh; setup_dotfiles "$1"'
        config = self.home / ".rcrc"
        self.shell(script, "rpi")
        self.shell(script, "rpi")
        self.shell(script, "arch", status=1)
        self.assertTrue(config.samefile(profiles / "rpi"))
        self.assertEqual(self.calls.read_text(), f"{config} -K\n" * 2)
        config.unlink()
        config.write_text("custom")
        self.shell(script, "arch", status=1)
        self.assertEqual(config.read_text(), "custom")

    def test_machine_boot_configuration(self):
        for machine, option, modules in (
            ("thinkpad", "modprobe.blacklist=sp5100_tco", "amdgpu"),
            ("macbook", "intel_iommu=on iommu=pt pm_async=off",
             "t2bce_dma t2bce_core t2bce_vhci usbhid hid_apple"),
        ):
            with self.subTest(machine=machine):
                output = self.shell("""
                    source linux/arch/bootloader.sh
                    source "linux/$1/bootloader.sh"
                    sudo() { if [[ $1 == tee ]]; then cat >&2; fi; }
                    write_machine_limine_config test-uuid
                    configure_boot_modules 2>&1
                """, machine)
                self.assertIn("rd.luks.name=test-uuid=root root=/dev/mapper/root", output)
                self.assertIn(option, output)
                self.assertIn("ENABLE_UKI=yes", output)
                self.assertIn(f"MODULES=({modules})", output)
                self.assertIn("sd-encrypt", output)

    def test_conflicting_root_parameters_stop_validation(self):
        script = """
            source linux/arch/bootloader.sh
            limine-entry-tool() { echo "$CMDLINE"; }
            CMDLINE="rd.luks.name=id=root root=/dev/mapper/root $1"
            validate_limine_kernel_cmdlines id root linux
        """
        self.shell(script, "")
        for conflict in ("cryptdevice=old", "root=/dev/sda", "rd.luks.name=id=other"):
            self.shell(script, conflict, status=1)

    def test_backup_jobs_and_repeat_runs(self):
        for name in ("brew", "restic", "ssh-keygen", "plutil", "ssh",
                     "pyra-backup", "brighid-backup", "rpi-backup"):
            self.stub(name)
        self.stub("launchctl", """
            case "$1" in
              bootstrap) echo "$3" >> "$HOME/calls" ;;
              print) test -s "$HOME/calls" ;;
            esac
        """)
        jobs = {
            "pyra": [("pyra-backup", 18, True), ("pyra-backup-t5", 19, False)],
            "brighid": [("brighid-backup-b2", 2, True),
                        ("brighid-backup", 3, False), ("rpi-backup", 6, False)],
        }
        for host, expected in jobs.items():
            self.stub("op", 'if [ "$1" = read ]; then echo dummy; fi')
            self.shell('./setup backups "$1"', host)
            for label, hour, b2 in expected:
                path = self.home / f"Library/LaunchAgents/local.{label}.plist"
                job = plistlib.loads(path.read_bytes())
                self.assertEqual(job["Label"], f"local.{label}")
                self.assertEqual(job["StartCalendarInterval"], {"Hour": hour, "Minute": 0})
                command = str(self.bin / (label.split("-")[0] + "-backup"))
                self.assertEqual(job["ProgramArguments"], [command] + (["--b2"] if b2 else []))
            self.stub("op", "exit 1")
            self.shell('./setup backups "$1"', host)
        self.assertEqual(len(self.calls.read_text().splitlines()), 5)
        self.stub("ssh", "exit 1")
        self.shell("./setup backups brighid", status=1)

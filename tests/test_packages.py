import tempfile
import unittest
from pathlib import Path

from checks.packages import inventory_errors


class InventoryValidationTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.arch = self.root / "linux/arch/packages"
        for group in ("common", "desktop", "thinkpad", "macbook"):
            (self.arch / group).mkdir(parents=True)
            for source in ("pacman", "aur"):
                (self.arch / group / f"{source}.txt").touch()
        self.apt = self.root / "linux/debian/packages/apt.txt"
        self.apt.parent.mkdir(parents=True)
        self.apt.touch()

    def test_independent_profiles_and_empty_lists(self):
        (self.arch / "thinkpad/pacman.txt").write_text("  git # comment\n\n# tools\n")
        (self.arch / "macbook/aur.txt").write_text("git\nfoo_bar-git\n")
        self.apt.write_text("git\ng++\nlibc6-dev\n")
        self.assertEqual(inventory_errors(self.root), [])

    def test_reports_both_locations_without_repeating_shared_errors(self):
        (self.arch / "common/pacman.txt").write_text("# tools\ngit\n")
        (self.arch / "desktop/pacman.txt").write_text("git # repeated\n")
        (self.arch / "macbook/aur.txt").write_text("git\n")
        self.apt.write_text("bat\n bat \n")
        errors = inventory_errors(self.root)
        self.assertEqual(len(errors), 3)
        self.assertIn("desktop/pacman.txt:1: duplicate git", errors[0])
        self.assertIn("macbook/aur.txt:1: conflicting sources for git", errors[1])
        for error in errors[:2]:
            self.assertIn("common/pacman.txt:2", error)
        self.assertIn("apt.txt:2: duplicate bat", errors[2])

    def test_missing_and_malformed_lists(self):
        (self.arch / "thinkpad/aur.txt").unlink()
        (self.arch / "common/pacman.txt").write_text("--needed\nfish git\n")
        self.apt.write_text("bad_name\n")
        errors = inventory_errors(self.root)
        self.assertEqual(len(errors), 4)
        self.assertIn("thinkpad/aur.txt: cannot read", "\n".join(errors))
        self.assertIn("apt.txt:1: invalid apt", "\n".join(errors))

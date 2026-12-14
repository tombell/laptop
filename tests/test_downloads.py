import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

FIXTURE = """
source common/bootstrap.sh
setup_laptop_root
curl() {
    while [[ $# -gt 0 && $1 != -o ]]; do shift; done
    printf '%s' "$PAYLOAD" > "$2"
    return "$CURL_STATUS"
}
"""

HOMEBREW = """
brew() { :; }
source macos/homebrew.sh
with_temp_dir install_homebrew
"""


class DownloadTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.scratch = self.home / "temporary files"
        self.scratch.mkdir()

    def run_script(self, script, payload, curl_status=0):
        result = subprocess.run(
            ["/bin/bash", "-c", FIXTURE + script],
            cwd=ROOT, capture_output=True, text=True,
            env={"HOME": str(self.home), "TMPDIR": str(self.scratch),
                 "PATH": "/bin:/usr/bin:/sbin", "PAYLOAD": payload,
                 "CURL_STATUS": str(curl_status)},
        )
        self.assertEqual(list(self.scratch.iterdir()), [])
        return result

    def test_bad_font_archive_keeps_installed_version(self):
        fonts = self.home / ".local/share/fonts"
        fonts.mkdir(parents=True)
        font = fonts / "IosevkaCustom.ttc"
        stamp = fonts / ".IosevkaCustom.version"
        font.write_text("original")
        stamp.write_text("previous")
        result = self.run_script("""
            if ! command -v sha256sum >/dev/null; then
                sha256sum() { shasum -a 256; }
            fi
            unzip() { touch "$HOME/extracted"; }
            source linux/shared/fonts.sh
        """, "corrupt archive")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("SHA-256 mismatch", result.stderr)
        self.assertFalse((self.home / "extracted").exists())
        self.assertEqual(font.read_text(), "original")
        self.assertEqual(stamp.read_text(), "previous")

    def test_failed_empty_and_malformed_installers_do_not_run(self):
        marker = 'touch "$HOME/executed"\n'
        for payload, status in ((marker, 18), ("", 0), (marker + "if", 0)):
            with self.subTest(payload=payload, status=status):
                result = self.run_script(HOMEBREW, payload, status)
                self.assertNotEqual(result.returncode, 0)
                if status:
                    self.assertEqual(result.returncode, status)
                self.assertFalse((self.home / "executed").exists())

    def test_valid_installer_runs_noninteractively(self):
        result = self.run_script(HOMEBREW, 'echo "$NONINTERACTIVE" > "$HOME/mode"')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.home / "mode").read_text(), "1\n")

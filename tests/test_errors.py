import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ErrorReportingTests(unittest.TestCase):
    def test_failure_context_and_cleanup(self):
        for command in ("fail", "(fail)", "value=$(fail)", "fail | cat"):
            with self.subTest(command=command), tempfile.TemporaryDirectory() as tmp:
                script = Path(tmp) / "example.sh"
                script.write_text(
                    'source common/bootstrap.sh\n'
                    'setup_laptop_root\n'
                    'setup_stage="Example setup"\n'
                    'trap \'touch "$HOME/cleaned"\' EXIT\n'
                    'fail() { /bin/sh -c "exit 37" private-argument; }\n'
                    f'{command}\n'
                )
                result = subprocess.run(
                    ["bash", str(script)], cwd=ROOT, capture_output=True,
                    text=True, env=dict(os.environ, HOME=tmp),
                )
                self.assertEqual(result.returncode, 37)
                self.assertEqual(result.stdout, "")
                lines = result.stderr.splitlines()
                self.assertTrue(lines)
                for line in lines:
                    self.assertRegex(
                        line,
                        r"^Error: Example setup failed \(.*/example\.sh:[1-9]\d*, exit status 37\)$",
                    )
                self.assertNotIn("private-argument", result.stderr)
                self.assertTrue((Path(tmp) / "cleaned").exists())

    def test_usage_errors_keep_their_own_message(self):
        result = subprocess.run(
            ["bash", "profiles/macos.sh", "unknown"], cwd=ROOT,
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 2)
        self.assertTrue(result.stderr.startswith("Usage:"))
        self.assertNotIn("exit status", result.stderr)

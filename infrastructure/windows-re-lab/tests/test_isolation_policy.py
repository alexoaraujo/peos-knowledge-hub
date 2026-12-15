from __future__ import annotations

import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class WindowsReLabIsolationTests(unittest.TestCase):
    def test_static_policy_passes(self) -> None:
        result = subprocess.run(
            [sys.executable, str(ROOT / "scripts" / "validate_isolation.py")],
            check=False,
            capture_output=True,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("PASS COST-001", result.stdout)
        self.assertIn("PASS NETWORK-CIDR", result.stdout)


if __name__ == "__main__":
    unittest.main()

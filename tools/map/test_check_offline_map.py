"""The local plan is useful before any licensed export is available."""

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from check_offline_map import report
from offline_coverage import coverage
from offline_region import CITY
from test_offline_region import make_export


SCRIPT = Path(__file__).with_name("check_offline_map.py")


class OfflinePlanTest(unittest.TestCase):
    def test_plan_keeps_unknown_sizes_and_real_counts_separate(self):
        result = subprocess.run([sys.executable, SCRIPT, "--plan"],
                                check=True, capture_output=True)
        info = json.loads(result.stdout)
        self.assertEqual(info["bundled_bytes"], {"boundary": 86288, "satellite": 717163})
        self.assertEqual(info["required"], dict(tiles=871, glyphs=97, sprites=4,
                                                 style=1, tilejson=1))
        self.assertEqual(info["intersecting_tiles"], 463)
        self.assertIsNone(info["map_export"])
        self.assertIsNone(info["city_download_bytes"])

    def test_successful_map_measurement_never_unblocks_full_city(self):
        with tempfile.TemporaryDirectory() as root:
            path = Path(root) / "test.db"
            make_export(path, coverage(CITY)[1])
            info = report(path)
            self.assertIsNone(info["city_download_bytes"])
            self.assertEqual(info["map_export"]["database_bytes"], path.stat().st_size)

    def test_sidecar_has_an_actionable_error_and_no_partial_result(self):
        with tempfile.TemporaryDirectory() as root:
            path = Path(root) / "private.db"
            path.write_bytes(b"pending")
            path.with_name("private.db-wal").touch()
            result = subprocess.run([sys.executable, SCRIPT, "--database", path],
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 1)
            self.assertEqual(result.stdout, "")
            self.assertIn("Bağımsız SQLite", result.stderr)
            self.assertNotIn("private.db", result.stderr)

    def test_missing_snapshot_fails_without_leaking_local_paths(self):
        result = subprocess.run([sys.executable, SCRIPT, "--database", "private-file.db"],
                                capture_output=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, b"")
        self.assertNotIn(b"private-file", result.stderr)

"""Check XYZ coordinates against the actual city boundary and exact tile edges."""

import json
from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from offline_coverage import coverage


MERSIN = Path(__file__).resolve().parents[2] / "app/assets/geo/cities/mersin.geojson"


class OfflineCoverageTest(unittest.TestCase):
    def test_mersin_per_zoom_and_xyz_order(self):
        clipped, rectangle = coverage(MERSIN)
        self.assertLessEqual(clipped, rectangle)
        for tiles, counts in [(clipped, [4, 4, 4, 10, 29, 92, 320]),
                              (rectangle, [4, 4, 4, 16, 48, 165, 630])]:
            self.assertEqual(Counter(z for z, _, _ in tiles),
                             dict(enumerate(counts, 6)))
        self.assertEqual({t for t in clipped if t[0] == 6},
                         {(6, 37, 24), (6, 37, 25), (6, 38, 24), (6, 38, 25)})

    def test_only_valid_integer_zoom_range(self):
        for start, end in [(0, 15), (10, 9), (-1, 10), (True, 6), (6, 6.5)]:
            with self.subTest(start=start, end=end), self.assertRaises(ValueError):
                coverage(MERSIN, start, end)

    def setUp(self):
        work = TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.path = Path(work.name) / "test.geojson"
        # At z6, 33.75°E is the common edge of x37 and x38.
        self.feature = {
            "type": "Feature",
            "properties": {"slug": "test", "bbox": [33.75, 36, 34, 36.1]},
            "geometry": {
                "type": "Polygon",
                "coordinates": [[[33.75, 36], [34, 36], [34, 36.1], [33.75, 36]]],
            },
        }

    def write(self, *features):
        self.path.write_text(json.dumps({"type": "FeatureCollection",
                                         "features": features}))

    def test_intersection_includes_edge_touching_tiles(self):
        self.write(self.feature)
        both = {(6, 37, 25), (6, 38, 25)}
        self.assertEqual(coverage(self.path, 6, 6), (both, both))

    def test_rejects_empty_ambiguous_or_wrong_city(self):
        for features in [[], [self.feature] * 2]:
            self.write(*features)
            with self.assertRaises(ValueError):
                coverage(self.path)
        self.feature["properties"]["slug"] = "other"
        self.write(self.feature)
        with self.assertRaises(ValueError):
            coverage(self.path)

    def test_country_sized_input_exceeds_single_province_budget(self):
        self.feature["properties"]["bbox"] = [25, 35, 45, 43]
        self.feature["geometry"]["coordinates"] = [
            [[25, 35], [45, 35], [45, 43], [25, 35]]
        ]
        self.write(self.feature)
        with self.assertRaisesRegex(ValueError, "budget"):
            coverage(self.path, 14, 14)

    def test_invalid_geometry_or_bounds(self):
        self.feature["properties"]["bbox"][0] = 32
        self.write(self.feature)
        with self.assertRaises(ValueError):
            coverage(self.path)
        for ring in [[], [[34, 36], [35, 36], [34, 36]],
                     [[33, 36], [34, 37], [33, 37], [34, 36], [33, 36]],
                     [[33, 36], [34, 37], [34, 90], [33, 36]]]:
            self.feature["geometry"]["coordinates"] = [ring]
            self.feature["properties"]["bbox"] = [33, 36, 34, 90 if [34, 90] in ring else 37]
            self.write(self.feature)
            with self.subTest(ring=ring), self.assertRaises(ValueError):
                coverage(self.path)

"""Offline checks for the actual packaged images. No GDAL or HTTP required."""

import hashlib
import json
import math
from pathlib import Path
import unittest

from PIL import Image


ROOT = Path(__file__).resolve().parents[2]
ATLAS = ROOT / "app/assets/geo/provinces.geojson"
IMAGES = ROOT / "app/assets/map/satellite"
MANIFEST = Path(__file__).with_name("satellite_sources.json")


class SatellitePackageTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = json.loads(MANIFEST.read_text())
        cls.records = cls.data["outputs"]
        cls.boxes = {
            f["properties"]["slug"]: f["properties"]["bbox"]
            for f in json.loads(ATLAS.read_text())["features"]
        }

    def test_every_province_has_one_distinct_image_within_budget(self):
        expected = set(self.boxes)
        self.assertEqual(81, len(expected))
        self.assertEqual(expected, set(self.records))
        self.assertEqual({slug + ".jpg" for slug in expected},
                         {item.name for item in IMAGES.iterdir()})
        self.assertEqual(81, len({m["sha256"] for m in self.records.values()}))
        self.assertEqual(hashlib.sha256(ATLAS.read_bytes()).hexdigest(),
                         self.data["atlas_sha256"])
        self.assertLessEqual(sum(p.stat().st_size for p in IMAGES.iterdir()),
                             35 * 1024**2)

    def test_web_mercator_aspect_full_coverage_and_file_integrity(self):
        def lat_y(degrees):
            return math.asinh(math.tan(math.radians(degrees)))

        self.assertEqual(self.data["projection"], "EPSG:3857")
        self.assertEqual(self.data["resolution_m"], 60)
        for slug, (west, south, east, north) in self.boxes.items():
            with self.subTest(slug=slug):
                info = self.records[slug]
                source = IMAGES / (slug + ".jpg")
                self.assertEqual(info["bytes"], source.stat().st_size)
                self.assertEqual(info["sha256"],
                                 hashlib.sha256(source.read_bytes()).hexdigest())
                with Image.open(source) as image:
                    self.assertEqual("JPEG", image.format)
                    self.assertEqual("RGB", image.mode)
                    self.assertNotIn("exif", image.info)
                    w, h = image.size
                    self.assertEqual((info["width"], info["height"]), (w, h))
                    if slug == "mersin":
                        self.assertEqual(2048, max(w, h))
                    else:
                        self.assertLessEqual(max(w, h), 1500)
                    x = math.radians(east - west)
                    y = lat_y(north) - lat_y(south)
                    # Both dimensions round independently to nearest pixel.
                    self.assertLessEqual(abs(w * y - h * x), (x + y) / 2)
                    image.draft("RGB", (96, 96))
                    self.assertTrue(all(hi - lo > 10 for lo, hi in image.getextrema()))
                self.assertGreater(info["land_pixels"], 0)
                self.assertEqual(0, info["uncovered"])
                self.assertLess(info["flagged_pixels"] / info["land_pixels"], 0.03)

    def test_pinned_sources_have_exact_provenance_and_licence_metadata(self):
        self.assertEqual("https://storage.googleapis.com/gcp-public-data-sentinel-2/",
                         self.data["source"])
        self.assertEqual("Contains modified Copernicus Sentinel data (2025)",
                         self.data["attribution"])
        ids = set()
        self.assertEqual(136, len(self.data["scenes"]))
        for grid, scenes in self.data["scenes"].items():
            self.assertTrue(scenes)
            for scene in scenes:
                path = scene["image"]
                self.assertNotIn(path, ids)
                self.assertTrue(path.startswith("L2/tiles/" + grid + "/"))
                self.assertRegex(path, r"/S2[BC]_MSIL2A_20250[78]\d{2}T")
                self.assertRegex(path, r"/IMG_DATA/R60m/T\w+_TCI_60m\.jp2$")
                for field in ("sha256", "scl_sha256", "inspire_sha256"):
                    self.assertRegex(scene[field], r"^[a-f0-9]{64}$")
                ids.add(path)
        self.assertEqual(208, len(ids))


if __name__ == "__main__":
    unittest.main()

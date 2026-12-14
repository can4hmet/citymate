"""Check foreground location declarations without an Android SDK."""

import unittest
from pathlib import Path
from xml.etree import ElementTree


MANIFEST = Path(__file__).resolve().parents[2] / "app/android/app/src/main/AndroidManifest.xml"
ANDROID_NAME = "{http://schemas.android.com/apk/res/android}name"


class ManifestTest(unittest.TestCase):
    def test_location_allows_approximate_and_precise_only_in_foreground(self):
        manifest = ElementTree.parse(MANIFEST)
        permissions = {
            element.get(ANDROID_NAME)
            for element in manifest.findall("uses-permission")
        }
        self.assertIn("android.permission.ACCESS_COARSE_LOCATION", permissions)
        self.assertIn("android.permission.ACCESS_FINE_LOCATION", permissions)
        self.assertNotIn("android.permission.ACCESS_BACKGROUND_LOCATION", permissions)


if __name__ == "__main__":
    unittest.main()

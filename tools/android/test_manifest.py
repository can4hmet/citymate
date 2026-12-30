"""Check native app configuration without an Android SDK."""

import plistlib
import unittest
from pathlib import Path
from xml.etree import ElementTree


MANIFEST = Path(__file__).resolve().parents[2] / "app/android/app/src/main/AndroidManifest.xml"
ANDROID_NAME = "{http://schemas.android.com/apk/res/android}name"


class ManifestTest(unittest.TestCase):
    def test_device_auth_uses_compatible_android_and_ios_hosts(self):
        main = MANIFEST.parent
        manifest = ElementTree.parse(MANIFEST)
        self.assertIn("android.permission.USE_BIOMETRIC", {
            node.get(ANDROID_NAME) for node in manifest.findall("uses-permission")
        })
        activity = main / "kotlin/com/citymate/citymate/MainActivity.kt"
        self.assertIn("MainActivity : FlutterFragmentActivity()", activity.read_text())
        for path in (main / "res").glob("values*/styles.xml"):
            for style in ElementTree.parse(path).findall("style"):
                if style.get("name") in {"LaunchTheme", "NormalTheme"}:
                    self.assertTrue(style.get("parent").startswith("Theme.AppCompat."), path)
        with (MANIFEST.parents[4] / "ios/Runner/Info.plist").open("rb") as plist:
            self.assertTrue(plistlib.load(plist)["NSFaceIDUsageDescription"].strip())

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

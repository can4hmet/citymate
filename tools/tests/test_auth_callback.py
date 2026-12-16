"""App Links owns the Supabase callback on both mobile platforms."""

import plistlib
import unittest
from pathlib import Path
from xml.etree import ElementTree

APP = Path(__file__).resolve().parents[2] / "app"
ANDROID = "{http://schemas.android.com/apk/res/android}"


class AuthCallbackTest(unittest.TestCase):
    def test_android_delivers_callback_only_to_app_links(self):
        manifest = ElementTree.parse(APP / "android/app/src/main/AndroidManifest.xml")
        activity = manifest.find("application/activity")
        callbacks = activity.findall("intent-filter/data")
        self.assertIn(
            ("io.citymate.app", "login-callback"),
            {(data.get(ANDROID + "scheme"), data.get(ANDROID + "host")) for data in callbacks},
        )
        settings = {
            tag.get(ANDROID + "name"): tag.get(ANDROID + "value")
            for tag in activity.findall("meta-data")
        }
        self.assertEqual(settings.get("flutter_deeplinking_enabled"), "false")

    def test_ios_delivers_callback_only_to_app_links(self):
        with (APP / "ios/Runner/Info.plist").open("rb") as file:
            info = plistlib.load(file)
        self.assertTrue(
            any("io.citymate.app" in entry["CFBundleURLSchemes"] for entry in info["CFBundleURLTypes"])
        )
        self.assertIs(info.get("FlutterDeepLinkingEnabled"), False)


if __name__ == "__main__":
    unittest.main()

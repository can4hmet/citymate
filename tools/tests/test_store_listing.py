"""Offline fixtures for the optional public store listing check."""

import json
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "cloud"))
import check_store_listing as store

PACKAGE = "com.citymate.citymate"
PUBLISHER = "Örnek Yayıncı"
ANDROID = f"https://play.google.com/store/apps/details?id={PACKAGE}"


def play_page(url=ANDROID, author=PUBLISHER, kind="SoftwareApplication"):
    structured = {"@type": kind, "author": {"name": author}, "url": url}
    return (f'<link href="{url}" rel="canonical">'
            f'<script type="application/ld+json">{json.dumps(structured)}</script>')


def apple_entry(**changes):
    return dict(bundleId=PACKAGE, sellerName=PUBLISHER, kind="software",
                trackId=1234567890, trackViewUrl="https://apps.apple.com/tr/app/citymate/id1234567890?uo=4") | changes


def catalog(*apps):
    return json.dumps(dict(resultCount=len(apps), results=apps))


class ListingTest(unittest.TestCase):
    def test_no_publisher_means_no_request(self):
        with patch.object(store, "fetch") as fetch:
            for platform in ("android", "ios"):
                self.assertEqual(store.check(platform, ""), "")
            fetch.assert_not_called()

    def test_identifiers_match_the_actual_app(self):
        for platform in ("android", "ios"):
            self.assertEqual(store.application_id(platform), PACKAGE)

    def test_only_official_targets_are_requested(self):
        with patch.object(store, "fetch", return_value=play_page()) as fetch:
            self.assertEqual(store.check("android", PUBLISHER), f"{PACKAGE}:{PACKAGE}")
            fetch.assert_called_once_with(ANDROID + "&hl=tr&gl=TR")
        with patch.object(store, "fetch", return_value=catalog(apple_entry())) as fetch:
            self.assertEqual(store.check("ios", PUBLISHER), f"{PACKAGE}:1234567890")
            fetch.assert_called_once_with(
                f"https://itunes.apple.com/lookup?bundleId={PACKAGE}&country=tr")

    def test_turkish_play_urls_may_include_storefront_parameters(self):
        url = f"https://play.google.com/store/apps/details?gl=TR&id={PACKAGE}&hl=tr"
        self.assertEqual(store.play_id(play_page(url), PUBLISHER), PACKAGE)
        for suffix in ("&gl=US", "&hl=de", "&id=other", "&gl=TR&gl=TR", "&token=x", "#other"):
            with self.subTest(suffix=suffix), self.assertRaises(ValueError):
                store.play_id(play_page(ANDROID + suffix), PUBLISHER)

    def test_play_rejects_wrong_owner_target_or_page(self):
        for html in ("", "not available", play_page(author="Other"), play_page(kind="Movie"),
                     play_page(url=ANDROID + ".clone"),
                     play_page(url=ANDROID.replace("play.google.com", "example.org")),
                     play_page() + play_page()):
            with self.subTest(html=html), self.assertRaises(ValueError):
                store.play_id(html, PUBLISHER)

    def test_apple_rejects_empty_ambiguous_foreign_or_invalid_entries(self):
        for payload in (catalog(),catalog(apple_entry(),apple_entry()),
                        catalog(apple_entry(kind="podcast")),
                        catalog(apple_entry(bundleId="com.other")),
                        catalog(apple_entry(sellerName="Other")),
                        catalog(apple_entry(trackId=1234)),
                        catalog(apple_entry(trackId="1234567890")),
                        catalog(apple_entry(trackViewUrl="https://example.org/id1234567890"))):
            with self.subTest(payload=payload), self.assertRaises(ValueError):
                store.apple_id(payload, PUBLISHER)


if __name__ == "__main__":
    unittest.main()

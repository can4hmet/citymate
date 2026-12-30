"""Emit a CityMate release define value only for the matching Turkish storefront."""

import argparse
from html.parser import HTMLParser
import json
import os
from pathlib import Path
import re
from urllib.parse import parse_qs, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

APP = Path(__file__).resolve().parents[2] / "app"
PACKAGE = "com.citymate.citymate"
PLAY = f"https://play.google.com/store/apps/details?id={PACKAGE}"
APPLE = f"https://itunes.apple.com/lookup?bundleId={PACKAGE}&country=tr"
PUBLISHER = {"android": "CITYMATE_PLAY_PUBLISHER", "ios": "CITYMATE_APP_STORE_SELLER"}


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def fetch(url):
    request = Request(url, headers={"User-Agent": "CityMate/StoreListingCheck"})
    with build_opener(NoRedirect).open(request, timeout=12) as response:
        limit = 8 * 1024 * 1024
        data = response.read(limit + 1)
        if response.status != 200 or response.url != url or len(data) > limit:
            raise ValueError("Unexpected store response")
        return data.decode("utf-8")


def application_id(platform):
    if platform == "android":
        project = (APP / "android/app/build.gradle.kts").read_text()
        ids = re.findall(r'^\s*applicationId\s*=\s*"([^"]+)"', project, re.M)
        if re.search(r'^\s*applicationIdSuffix\b', project, re.M):
            raise ValueError("Check variant-specific package names")
    else:
        project = (APP / "ios/Runner.xcodeproj/project.pbxproj").read_text()
        ids = [item for item in re.findall(r'^\s*PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);', project, re.M)
               if not item.endswith(".RunnerTests")]
    if set(ids) != {PACKAGE}:
        raise ValueError("Review changed application identifiers")
    return PACKAGE


class PlayPage(HTMLParser):
    def __init__(self):
        super().__init__()
        self.canonical = []
        self.apps = []
        self.structured = False

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "link" and attrs.get("rel") == "canonical":
            self.canonical.append(attrs.get("href"))
        if tag == "script":
            self.structured = attrs.get("type") == "application/ld+json"

    def handle_endtag(self, tag):
        if tag == "script":
            self.structured = False

    def handle_data(self, data):
        if self.structured:
            obj = json.loads(data)
            if isinstance(obj, dict) and obj.get("@type") in ("SoftwareApplication", "MobileApplication"):
                self.apps.append(obj)


def play_url(url):
    if not isinstance(url, str):
        return False
    target = urlsplit(url)
    params = parse_qs(target.query, keep_blank_values=True, strict_parsing=True)
    return (target.scheme == "https" and target.netloc == "play.google.com"
            and target.path == "/store/apps/details" and not target.fragment
            and params.pop("id", None) == [PACKAGE]
            and params.pop("hl", ["tr"]) == ["tr"]
            and params.pop("gl", ["TR"]) == ["TR"] and not params)


def play_id(html, publisher):
    page = PlayPage()
    page.feed(html)
    page.close()
    if len(page.canonical) != 1 or not play_url(page.canonical[0]) or len(page.apps) != 1:
        raise ValueError("No unique Play listing for this package")
    app = page.apps[0]
    if not play_url(app.get("url", PLAY)) or app["author"]["name"] != publisher:
        raise ValueError("Unexpected Play application or developer")
    return PACKAGE


def apple_id(payload, seller):
    obj = json.loads(payload)
    if obj["resultCount"] != 1 or len(obj["results"]) != 1:
        raise ValueError("No unique App Store listing")
    app = obj["results"][0]
    track = app["trackId"]
    if (app["kind"] != "software" or app["bundleId"] != PACKAGE or app["sellerName"] != seller
            or type(track) is not int or not 0 < track < 10**19
            or not re.fullmatch(rf"https://apps\.apple\.com/tr/app/(?:[^/?#]+/)?id{track}(?:\?[^#]*)?",
                                app["trackViewUrl"])):
        raise ValueError("Unexpected App Store application or seller")
    return str(track)


def check(platform, publisher):
    # Pre-release builds must work offline and never query either storefront.
    publisher = publisher.strip()
    if not publisher:
        return ""
    package = application_id(platform)
    if platform == "android":
        store_id = play_id(fetch(PLAY + "&hl=tr&gl=TR"), publisher)
    else:
        store_id = apple_id(fetch(APPLE), publisher)
    return f"{package}:{store_id}"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=PUBLISHER)
    platform = parser.parse_args().platform
    try:
        print(check(platform, os.environ.get(PUBLISHER[platform], "")))
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise SystemExit(f"Cannot verify {platform} store listing ({type(error).__name__}). "
                         f"Check the public listing and {PUBLISHER[platform]}.") from None

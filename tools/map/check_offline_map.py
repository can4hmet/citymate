"""Inventory Mersin's map requirements or check a local MapLibre export."""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import sys

from offline_coverage import coverage
from offline_region import ASSETS, CITY, InvalidRegion, inspect_region, require, required_resources


def report(database: Path | None):
    clipped, rectangle = coverage(CITY)
    boundary = CITY.read_bytes()
    image = (ASSETS / "map/satellite/mersin.jpg").read_bytes()
    manifest = Path(__file__).with_name("satellite_sources.json")
    source = json.loads(manifest.read_bytes())["outputs"]["mersin"]
    require(hashlib.sha256(image).hexdigest() == source["sha256"],
            "Uydu görüntüsü doğrulanamadı.")
    return {
        "city": "mersin",
        "bundled_bytes": {"boundary": len(boundary), "satellite": len(image)},
        "intersecting_tiles": len(clipped),
        "rectangle_by_zoom": Counter(z for z, _, _ in rectangle),
        "required": dict(tiles=len(rectangle), **required_resources()),
        "map_export": inspect_region(database, rectangle) if database else None,
        # A map is one component of the Premium city package (requirements §9).
        "city_download_bytes": None,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--plan", action="store_true", help="Yalnızca yerel kapsamı hesapla")
    mode.add_argument("--database", type=Path, help="Mersin için ayrılmış MapLibre kopyası")
    args = parser.parse_args()
    try:
        result = report(args.database)
    except InvalidRegion as error:
        print(f"Harita ölçülemedi. {error}", file=sys.stderr)
        return 1
    except (ValueError, OSError, LookupError, TypeError):
        # SQLite and parser errors may contain paths, URLs or raw input.
        print("Harita ölçülemedi. Yerel dosyaları ve bölge profilini denetle.",
              file=sys.stderr)
        return 1
    print(json.dumps(result, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())

"""Turns the HDX province boundaries into the two GeoJSON assets the app ships.

Same contract as tools/icons/process_logo.py and tools/palette/oklch.py: a
checked-in source goes in, generated assets come out, and nothing downstream
is ever hand-edited. Re-run this script instead.

Two assets, because they answer two different questions at two different
scales:

  provinces.geojson  All 81 provinces, drawn on the city-selection screen
                     with the whole country in frame. Simplified hard — at
                     that scale a coastline detail smaller than a pixel is
                     bytes with nothing to show for them.

  mersin.geojson     Mersin alone, at the source's own resolution. This one
                     is the mask: everything outside it is not dimmed but
                     removed (CLAUDE.md §2), so its edge is the app's
                     signature and is looked at from close up.

Why TopoJSON in the middle. Simplifying each province on its own moves the
shared border between two neighbours in two different directions, and the
country ends up hairline-cracked and overlapped along every internal border.
TopoJSON splits the polygons into arcs first, so a shared border exists once
and both provinces get the same simplified copy of it.

Why Visvalingam-Whyatt rather than Douglas-Peucker. VW ranks each vertex by
the area of the triangle it forms with its neighbours and drops the smallest
first, which keeps a coastline looking like a coastline as it thins. DP
measures perpendicular distance and, at the ratios needed here, flattens bays
into chords. The epsilon below is therefore an *area* in square degrees, not
a distance — the two algorithms' parameters are not comparable.

Requires: topojson, shapely, simplification (installed once for this script).

Run:  python tools/geo/build_boundaries.py
"""

from __future__ import annotations

import json
import pathlib

import topojson

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE_DIR = ROOT / "tools/geo/source"
GEOMETRY_SOURCE = SOURCE_DIR / "provinces.geojson"
METADATA_SOURCE = SOURCE_DIR / "provinces_meta.json"
OUT_DIR = ROOT / "app/assets/geo"
PROVINCES_ASSET = OUT_DIR / "provinces.geojson"
MERSIN_ASSET = OUT_DIR / "mersin.geojson"

# The provinces the app actually opens. Everything else is still drawn — the
# map reads as the whole country from the first launch — but its card says
# "yakında" rather than offering a way in (CLAUDE.md §4).
#
# Mersin is the pilot (§14) and stays first in every sense: it is the one
# whose data is being filled in. The five beside it are the country's
# largest by population and the ones a first-time user is most likely to
# reach for; opening them means the picker answers a tap on İstanbul with a
# city rather than with "not yet". They arrive with the map and the boundary
# and without businesses, which is the honest state of them.
OPEN_PROVINCE_IDS = {
    "TR-P-33",  # Mersin — pilot
    "TR-P-34",  # İstanbul
    "TR-P-06",  # Ankara
    "TR-P-35",  # İzmir
    "TR-P-01",  # Adana
    "TR-P-42",  # Konya
}
MERSIN_ID = "TR-P-33"

# Minimum triangle area, in square degrees, a vertex must be worth to survive.
# 5e-5 deg^2 is roughly a 300 m x 2 km sliver. On a 400 pt phone with the
# whole country in frame one pixel spans ~0.05 deg, so this keeps detail
# about four zoom steps finer than the screen it is drawn on — enough that
# the province stays honest during the fly-in, before the mask takes over.
PROVINCE_SIMPLIFY_EPSILON = 5e-5

# Quantisation grid handed to TopoJSON before simplifying. 1e6 over the
# country's ~19 deg span is ~2 m — far below the rounding below, so it costs
# no visible accuracy and gives the arc matcher exact integers to compare.
PREQUANTIZE = 1_000_000

# Coordinate decimals in the emitted files. Four is ~11 m, invisible at the
# selection screen's scale. Five is ~1 m, which is the resolution the mask
# edge is actually inspected at.
PROVINCE_DECIMALS = 4
MERSIN_DECIMALS = 5

# Budgets from the plan. Exceeding one is a build failure, not a warning:
# the whole point of the pipeline is that the app's size is a decision and
# not a surprise.
PROVINCES_BUDGET_BYTES = 400 * 1024
MERSIN_BUDGET_BYTES = 120 * 1024


def round_ring(ring, decimals):
    """Round a ring's coordinates, dropping vertices rounding made identical.

    Rounding can collapse two neighbouring vertices onto the same point, and
    a ring carrying repeated points is still valid GeoJSON but wastes bytes
    and makes some renderers draw a degenerate segment. Rings that fall below
    four points are no longer rings and are dropped by the caller.
    """
    out = []
    for lon, lat in ring:
        point = [round(lon, decimals), round(lat, decimals)]
        if not out or out[-1] != point:
            out.append(point)
    if len(out) >= 2 and out[0] != out[-1]:
        out.append(list(out[0]))
    return out


def round_geometry(geometry, decimals):
    """Round a Polygon or MultiPolygon, dropping rings that collapse."""
    kind = geometry["type"]
    if kind == "Polygon":
        polygons = [geometry["coordinates"]]
    elif kind == "MultiPolygon":
        polygons = geometry["coordinates"]
    else:
        raise ValueError(f"unexpected geometry {kind}")

    kept = []
    for polygon in polygons:
        rings = [round_ring(ring, decimals) for ring in polygon]
        rings = [ring for ring in rings if len(ring) >= 4]
        # A polygon whose outer ring collapsed is gone, and holes without an
        # outer ring are meaningless. Only happens to islands smaller than
        # the rounding grid.
        if rings:
            kept.append(rings)

    if not kept:
        raise ValueError("geometry rounded away entirely")
    if len(kept) == 1:
        return {"type": "Polygon", "coordinates": kept[0]}
    return {"type": "MultiPolygon", "coordinates": kept}


def count_points(geometry):
    coordinates = geometry["coordinates"]
    if geometry["type"] == "Polygon":
        return sum(len(ring) for ring in coordinates)
    return sum(len(ring) for polygon in coordinates for ring in polygon)


def load_metadata():
    """Map province id to the fields the app needs, from the source's own table.

    The geometry file carries ids only — no names, no centroids — so the
    names the user reads and the camera targets both come from here rather
    than from a list typed out in this script, which would be a second copy
    of the truth waiting to disagree with the first.
    """
    records = json.loads(METADATA_SOURCE.read_text(encoding="utf-8"))
    return {record["id"]: record for record in records}


def properties_for(record):
    west, south, east, north = record["bbox"]
    return {
        "id": record["plate_code"],
        "name": record["name"],
        "slug": record["slug"],
        "open": record["id"] in OPEN_PROVINCE_IDS,
        "lon": round(record["centroid"]["lon"], 5),
        "lat": round(record["centroid"]["lat"], 5),
        "bbox": [
            round(west, 5),
            round(south, 5),
            round(east, 5),
            round(north, 5),
        ],
    }


def write_asset(path, collection, budget):
    # Separators without spaces: this is machine-read, and the whitespace a
    # pretty printer adds is roughly a fifth of the file.
    text = json.dumps(collection, ensure_ascii=False, separators=(",", ":"))
    path.write_text(text, encoding="utf-8", newline="\n")
    size = len(text.encode("utf-8"))
    points = sum(count_points(f["geometry"]) for f in collection["features"])
    status = "ok" if size <= budget else "OVER BUDGET"
    print(
        f"  {path.relative_to(ROOT).as_posix():<32}"
        f"{len(collection['features']):>3} features"
        f"{points:>8} points"
        f"{size / 1024:>9.1f} KB"
        f"  (budget {budget / 1024:.0f} KB, {status})"
    )
    return size <= budget


def build_provinces(source, metadata):
    """Simplify all 81 provinces together, so shared borders stay shared."""
    topology = topojson.Topology(
        source,
        prequantize=PREQUANTIZE,
        toposimplify=PROVINCE_SIMPLIFY_EPSILON,
        simplify_algorithm="vw",
        simplify_with="simplification",
        shared_coords=False,
    )
    simplified = json.loads(topology.to_geojson())

    features = []
    for feature in simplified["features"]:
        record = metadata[feature["properties"]["id"]]
        features.append(
            {
                "type": "Feature",
                "properties": properties_for(record),
                "geometry": round_geometry(feature["geometry"], PROVINCE_DECIMALS),
            }
        )
    features.sort(key=lambda feature: feature["properties"]["id"])
    return {"type": "FeatureCollection", "features": features}


def build_mersin(source, metadata):
    """Emit Mersin at the source's own resolution — this one is the mask.

    No simplification: the file is under budget as it stands, and every
    vertex removed here shows up as a straight segment on the one edge in
    the app that is looked at from a city's distance.
    """
    feature = next(
        f for f in source["features"] if f["properties"]["id"] == MERSIN_ID
    )
    return {
        "type": "FeatureCollection",
        "features": [
            {
                "type": "Feature",
                "properties": properties_for(metadata[MERSIN_ID]),
                "geometry": round_geometry(feature["geometry"], MERSIN_DECIMALS),
            }
        ],
    }


def main():
    source = json.loads(GEOMETRY_SOURCE.read_text(encoding="utf-8"))
    metadata = load_metadata()

    missing = {f["properties"]["id"] for f in source["features"]} - set(metadata)
    if missing:
        raise SystemExit(
            f"geometry has provinces the metadata does not: {sorted(missing)}"
        )
    if len(source["features"]) != 81:
        raise SystemExit(f"expected 81 provinces, source has {len(source['features'])}")

    source_points = sum(count_points(f["geometry"]) for f in source["features"])
    print(f"source: {len(source['features'])} provinces, {source_points} points")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    within_budget = [
        write_asset(
            PROVINCES_ASSET,
            build_provinces(source, metadata),
            PROVINCES_BUDGET_BYTES,
        ),
        write_asset(
            MERSIN_ASSET,
            build_mersin(source, metadata),
            MERSIN_BUDGET_BYTES,
        ),
    ]
    if not all(within_budget):
        raise SystemExit(
            "an asset is over its size budget — raise the epsilon or the "
            "budget, deliberately"
        )


if __name__ == "__main__":
    main()

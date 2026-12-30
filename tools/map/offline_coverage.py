"""Compute local XYZ coverage for one detailed CityMate province (Shapely 2)."""

import json
import math
from bisect import bisect_left, bisect_right
from pathlib import Path

from shapely import box, from_geojson
from shapely.errors import ShapelyError
from shapely.prepared import prep


Tile = tuple[int, int, int]
# The largest bundled province rectangle spans 29,386 tiles at z0–14.
MAX_RECTANGLE_TILES = 50_000


def province(path: Path):
    data = json.loads(path.read_text(encoding="utf-8"))
    try:
        feature, = data["features"]
        if data["type"] != "FeatureCollection" or feature["type"] != "Feature":
            raise ValueError("Expected a single city feature")
        properties = feature["properties"]
        if properties["slug"] != path.stem:
            raise ValueError("City slug and filename disagree")
        raw = feature["geometry"]
        if raw["type"] not in ("MultiPolygon", "Polygon"):
            raise ValueError("Expected a polygon or multipolygon")
        geometry = from_geojson(json.dumps(raw, allow_nan=False))
        if geometry.is_empty or not geometry.is_valid:
            raise ValueError("Invalid city polygon")
        west, south, east, north = geometry.bounds
        if not (25 <= west < east <= 45 and 35 <= south < north <= 43):
            raise ValueError("City bounds outside Türkiye")
        # build_boundaries.py stores bbox to five decimals. Use the actual
        # coordinates below so rounding cannot add or lose a boundary tile.
        for value, bound in zip(properties["bbox"], geometry.bounds, strict=True):
            if not math.isclose(value, bound, rel_tol=0, abs_tol=0.0000050001):
                raise ValueError("City bounds and geometry disagree")
    except (KeyError, TypeError, ShapelyError, OverflowError) as exc:
        raise ValueError("Invalid city GeoJSON") from exc
    return geometry


def _indices(n, edge, start, end):
    # Closed intersections include both tiles sharing an exact boundary.
    edges = range(n + 1)
    return range(bisect_left(edges, start, key=edge) - 1,
                 bisect_right(edges, end, key=edge))


def coverage(
    path: Path, min_zoom: int = 6, max_zoom: int = 12
) -> tuple[set[Tile], set[Tile]]:
    """Return (province intersections, enclosing rectangle) as XYZ tile sets."""
    if (type(min_zoom) is not int or type(max_zoom) is not int
            or not 0 <= min_zoom <= max_zoom <= 14):
        raise ValueError("Expected integer zoom levels 0 <= min <= max <= 14")
    polygon = province(path)
    west, south, east, north = polygon.bounds
    region = prep(polygon)
    clipped, rectangle = set(), set()
    for z in range(min_zoom, max_zoom + 1):
        n = 1 << z

        def longitude(i):
            return i / n * 360 - 180

        # XYZ y increases southwards. Negate latitude for ascending edge order.
        def negative_latitude(i):
            return math.degrees(math.atan(math.sinh(math.pi * (2 * i / n - 1))))

        columns = _indices(n, longitude, west, east)
        rows = _indices(n, negative_latitude, -north, -south)
        if len(rectangle) + len(columns) * len(rows) > MAX_RECTANGLE_TILES:
            raise ValueError("Requested area exceeds the single-province tile budget")
        for x in columns:
            for y in rows:
                rectangle.add((z, x, y))
                if region.intersects(box(longitude(x), -negative_latitude(y + 1),
                                         longitude(x + 1), -negative_latitude(y))):
                    clipped.add((z, x, y))
    return clipped, rectangle

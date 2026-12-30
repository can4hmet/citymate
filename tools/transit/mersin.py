"""Spatial preflight for the Mersin city bus pilot. Inputs are (lat, lon)."""
from functools import lru_cache
import json
from math import cos, radians, sqrt
from pathlib import Path

from shapely.geometry import LineString, MultiPoint, shape
from shapely.prepared import prep


BOUNDARY = Path(__file__).resolve().parents[2] / "app/assets/geo/cities/mersin.geojson"
METRES_PER_DEGREE = radians(1) * 6_371_000
MAX_OFFSET_METRES = 100


@lru_cache(maxsize=1)
def _city():
    feature, = json.loads(BOUNDARY.read_text(encoding="utf-8"))["features"]
    polygon = shape(feature["geometry"])
    if feature["properties"]["slug"] != "mersin" or not polygon.is_valid or polygon.is_empty:
        raise ValueError("Geçersiz Mersin sınırı")
    return prep(polygon)


def _first_match(stop, start, end, lower):
    """Earliest fraction >= lower inside the stop's tolerance circle."""
    lat, lon = stop
    east = METRES_PER_DEGREE * cos(radians(lat))
    x, y = (lon - start[1]) * east, (lat - start[0]) * METRES_PER_DEGREE
    dx = (end[1] - start[1]) * east
    dy = (end[0] - start[0]) * METRES_PER_DEGREE
    length2 = dx * dx + dy * dy
    if not length2:  # A duplicate vertex contributes no new positions.
        return None
    projection = (x * dx + y * dy) / length2
    distance2 = (x * dy - y * dx) ** 2 / length2
    if distance2 > MAX_OFFSET_METRES ** 2:
        return None
    radius = sqrt((MAX_OFFSET_METRES ** 2 - distance2) / length2)
    earliest = max(lower, projection - radius)
    return earliest if earliest <= min(1, projection + radius) else None


def check_route(stops, route):
    """Check an ordered stop pattern against its actual directed polyline."""
    city = _city()
    if not city.covers(LineString([(lon, lat) for lat, lon in route])):
        return "Güzergâh Mersin sınırını aşıyor."
    if not city.covers(MultiPoint([(lon, lat) for lat, lon in stops])):
        return "Durak Mersin sınırının dışında."

    # Keeping the earliest feasible position leaves all later visits available
    # on loops. A nearest-point lookup can jump to the wrong leg of a trip.
    segment, lower = 0, 0.0
    for index, stop in enumerate(stops, 1):
        while segment + 1 < len(route):
            match = _first_match(stop, route[segment], route[segment + 1], lower)
            if match is not None:
                lower = match
                break
            segment += 1
            lower = 0.0
        else:
            return f"{index}. durak güzergâh yönü veya {MAX_OFFSET_METRES} m sınırıyla uyuşmuyor."
    return None

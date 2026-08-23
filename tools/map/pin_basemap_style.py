"""Pins OpenFreeMap's vector style as CityMate's basemap skeleton.

What this produces is deliberately *not* a usable MapLibre style. Every
colour is stripped out of it and replaced with a role name; the app puts the
colours back from AppColors at runtime. That is the whole point: CLAUDE.md
§10 defines a map theme as three tokens, and a style file carrying its own
hex values would be a second palette quietly disagreeing with the first the
first time someone edits one of them.

Why OpenFreeMap. No API key exists to leak into the client (§1.8), no quota,
MIT + OpenStreetMap data. The same style can later be served from our own
tiles without the app changing, which is the road §9's offline packages have
to travel.

Why the "dark" style as the donor. The style is used for structure only —
which layers exist, their filters, widths and zoom ranges — since the colours
are discarded either way. Of OpenFreeMap's four, "dark" is the one that has
no POI layers at all: no shops, no restaurants, no brand names baked into
the basemap. §2 says every point on CityMate's map is CityMate's own data,
and the cleanest way to honour that is to start from a style that never had
anyone else's.

What is dropped, and why:

  ne2_shaded         A Natural Earth raster source no dark-style layer draws
                     from. Left in, it is a network request for nothing.
  place_country_*    Country and state labels. At city zoom they are noise;
  place_state        at country zoom they collide with the province labels
                     the selection screen draws itself.
  road_oneway*       One-way arrows. They are a navigation affordance, and
                     CityMate is explicitly not a navigation app (§2). They
                     are also the only sprite-tinted layers, so dropping
                     them keeps the "no colour in this file" rule absolute.

Run:  python tools/map/pin_basemap_style.py
"""

from __future__ import annotations

import json
import pathlib
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "app/assets/map/openfreemap_base.json"

STYLE_URL = "https://tiles.openfreemap.org/styles/dark"

# Layers removed outright — see the module docstring for each one's reason.
DROPPED_LAYERS = {
    "place_state",
    "place_country_other",
    "place_country_minor",
    "place_country_major",
    "road_oneway",
    "road_oneway_opposite",
}

# Every colour-valued paint property in the donor style, and the role
# CityMate paints it with. This table is the contract: if OpenFreeMap
# re-cuts the style and a layer appears that is not listed here, the build
# stops rather than shipping a layer nobody chose a colour for.
#
# The roles themselves are defined in app/lib/features/map/data/map_style.dart.
ROLES = {
    "background": {"background-color": "land"},
    "water": {"fill-color": "water"},
    "landcover_ice_shelf": {"fill-color": "landRaised"},
    "landcover_glacier": {"fill-color": "landRaised"},
    "landuse_residential": {"fill-color": "landRaised"},
    "landcover_wood": {"fill-color": "landRaised"},
    "landuse_park": {"fill-color": "landRaised"},
    "waterway": {"line-color": "water"},
    "water_name": {"text-color": "label", "text-halo-color": "labelHalo"},
    "building": {"fill-color": "building", "fill-outline-color": "buildingOutline"},
    "aeroway-taxiway": {"line-color": "roadMinor"},
    "aeroway-runway-casing": {"line-color": "roadCasing"},
    "aeroway-area": {"fill-color": "landRaised"},
    "aeroway-runway": {"line-color": "roadBody"},
    "road_area_pier": {"fill-color": "landRaised"},
    "road_pier": {"line-color": "landRaised"},
    "highway_path": {"line-color": "roadMinor"},
    "highway_minor": {"line-color": "roadMinor"},
    "highway_major_casing": {"line-color": "roadCasing"},
    "highway_major_inner": {"line-color": "roadBody"},
    # The "subtle" layers are the low-zoom stand-ins, drawn before the
    # casing/body pair switches on. They take the casing colour so a major
    # road is still a visible line before it is wide enough to have edges.
    "highway_major_subtle": {"line-color": "roadCasing"},
    "highway_motorway_casing": {"line-color": "roadCasing"},
    "highway_motorway_inner": {"line-color": "roadBody"},
    "highway_motorway_subtle": {"line-color": "roadCasing"},
    "railway_transit": {"line-color": "rail"},
    "railway_transit_dashline": {"line-color": "railDash"},
    "railway_minor": {"line-color": "rail"},
    "railway_minor_dashline": {"line-color": "railDash"},
    "railway": {"line-color": "rail"},
    "railway_dashline": {"line-color": "railDash"},
    "highway_name_other": {"text-color": "label", "text-halo-color": "labelHalo"},
    "highway_name_motorway": {"text-color": "label"},
    "boundary_state": {"line-color": "boundary"},
    "boundary_country_z0-4": {"line-color": "boundary"},
    "boundary_country_z5-": {"line-color": "boundary"},
    "place_other": {"text-color": "label", "text-halo-color": "labelHalo"},
    "place_suburb": {"text-color": "label", "text-halo-color": "labelHalo"},
    "place_village": {"text-color": "label", "text-halo-color": "labelHalo"},
    "place_town": {"text-color": "label", "text-halo-color": "labelHalo"},
    "place_city": {"text-color": "label", "text-halo-color": "labelHalo"},
    "place_city_large": {"text-color": "label", "text-halo-color": "labelHalo"},
}

# Source layers that carry business and brand names. The donor style has
# none of them, and this check is here so that stays true after a re-pin
# rather than being rediscovered on a screenshot.
FORBIDDEN_SOURCE_LAYERS = {"poi", "poi_label", "aerodrome_label"}

# The label every symbol layer reads. The donor concatenates name:latin and
# name:nonlatin onto two lines, which for Turkey means either a needless
# line break or a transliteration of a name that is already Latin. `name` is
# OpenStreetMap's local name — in Turkey, the Turkish one — so preferring
# name:tr and falling back to it gives the spelling a Turkish reader expects.
LOCAL_NAME = ["coalesce", ["get", "name:tr"], ["get", "name"]]

# Symbol layers whose label is a road reference number, not a place name.
REFERENCE_LABEL_LAYERS = {"highway_name_motorway"}


def is_colour_property(name):
    return name.endswith("-color")


def strip_colours(layer):
    """Move a layer's colour properties out of paint and into role metadata."""
    roles = ROLES.get(layer["id"])
    paint = layer.get("paint", {})
    found = {name for name in paint if is_colour_property(name)}

    if roles is None:
        raise SystemExit(
            f"layer '{layer['id']}' has no role assigned. OpenFreeMap's style "
            f"has changed; decide what colour it should take and add it to "
            f"ROLES (or to DROPPED_LAYERS)."
        )
    if found != set(roles):
        raise SystemExit(
            f"layer '{layer['id']}' paints {sorted(found)} but ROLES lists "
            f"{sorted(roles)} — the style changed under the table."
        )

    for name in found:
        del paint[name]
    if paint:
        layer["paint"] = paint
    else:
        layer.pop("paint", None)

    metadata = layer.setdefault("metadata", {})
    metadata["citymate:roles"] = roles
    return layer


def localise_labels(layer):
    if layer["type"] != "symbol":
        return layer
    if layer["id"] in REFERENCE_LABEL_LAYERS:
        return layer
    layout = layer.get("layout")
    if layout and "text-field" in layout:
        layout["text-field"] = LOCAL_NAME
    return layer


def main():
    # Named rather than left as python-urllib, which the CDN answers with a
    # 403. A tool that fetches someone else's work should say who it is.
    request = urllib.request.Request(
        STYLE_URL,
        headers={"User-Agent": "CityMate-basemap-pin/1.0 (+https://citymate.app)"},
    )
    with urllib.request.urlopen(request) as response:
        style = json.loads(response.read().decode("utf-8"))

    if style.get("version") != 8:
        raise SystemExit(f"unexpected style version {style.get('version')}")

    kept = [layer for layer in style["layers"] if layer["id"] not in DROPPED_LAYERS]
    dropped = len(style["layers"]) - len(kept)
    if dropped != len(DROPPED_LAYERS):
        present = {layer["id"] for layer in style["layers"]}
        raise SystemExit(
            f"expected to drop {sorted(DROPPED_LAYERS)}, but the style is "
            f"missing {sorted(DROPPED_LAYERS - present)}"
        )

    smuggled = {
        layer["id"]
        for layer in kept
        if layer.get("source-layer") in FORBIDDEN_SOURCE_LAYERS
    }
    if smuggled:
        raise SystemExit(
            f"these layers draw someone else's businesses onto our map, which "
            f"§2 does not allow: {sorted(smuggled)}"
        )

    kept = [localise_labels(strip_colours(layer)) for layer in kept]

    used_sources = {layer["source"] for layer in kept if "source" in layer}
    sources = {
        name: source
        for name, source in style["sources"].items()
        if name in used_sources
    }

    pinned = {
        "version": 8,
        "name": "CityMate basemap skeleton",
        "metadata": {
            "citymate:origin": STYLE_URL,
            "citymate:note": (
                "Generated by tools/map/pin_basemap_style.py. Colours are "
                "removed on purpose — see metadata.citymate:roles on each "
                "layer and features/map/data/map_style.dart."
            ),
        },
        "sprite": style["sprite"],
        "glyphs": style["glyphs"],
        "sources": sources,
        "layers": kept,
    }

    text = json.dumps(pinned, ensure_ascii=False, separators=(",", ":"))

    # The rule this file exists to enforce, checked rather than assumed: no
    # colour survives anywhere in it, including inside a filter or a layout
    # expression where the property-name scan above would not have looked.
    smells = [token for token in ("rgb(", "rgba(", "hsl(", "hsla(", '"#') if token in text]
    if smells:
        raise SystemExit(f"a colour literal survived the strip: {smells}")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8", newline="\n")

    print(f"pinned {STYLE_URL}")
    print(f"  layers kept    {len(kept)} (dropped {sorted(DROPPED_LAYERS)})")
    print(f"  sources kept   {sorted(sources)}")
    print(f"  {OUT.relative_to(ROOT).as_posix()}  {len(text.encode()) / 1024:.1f} KB")


if __name__ == "__main__":
    main()

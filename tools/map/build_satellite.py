#!/usr/bin/env python3
"""Build reproducible, offline provincial satellite images. See docs/veri-kaynaklari.md.

Run with system Python, GDAL (JP2OpenJPEG), Pillow and NumPy.
The default downloads only the scenes pinned by the manifest. --discover
is for a deliberate source refresh, followed by visual review of all images.
"""
import argparse
import concurrent.futures
from functools import cache as memoize
import hashlib
import json
import math
import os
from pathlib import Path
import re
import shutil
import tempfile
import time
import urllib.error
import urllib.request
from xml.etree import ElementTree as ET

import numpy as np
from osgeo import gdal, ogr, osr
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "app/assets"
ATLAS = ASSETS / "geo/provinces.geojson"
OUTPUT = ASSETS / "map/satellite"
MANIFEST = Path(__file__).with_name("satellite_sources.json")
BASE = "https://storage.googleapis.com/gcp-public-data-sentinel-2/"
YEAR = 2025
MAX_PACKAGE = 35 * 1024**2
MAX_SIDE = 2048
MAX_TRANSFER = 1_500_000_000
gdal.UseExceptions()
gdal.SetCacheMax(128 * 1024**2)
gdal.SetConfigOption("GDAL_NUM_THREADS", "1")


def crs(code):
    ref = osr.SpatialReference()
    ref.ImportFromEPSG(code)
    ref.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    return ref


@memoize
def provinces():
    rows = json.loads(ATLAS.read_text())["features"]
    if len(rows) != 81 or len({r["properties"]["slug"] for r in rows}) != 81:
        raise ValueError("Expected 81 distinct provinces")
    return {r["properties"]["slug"]: r["properties"]["bbox"] for r in rows}


def tile_grid():
    """Enumerate nominal MGRS squares across Turkish province rectangles."""
    cells = {}
    for zone in range(35, 39):
        transform = osr.CoordinateTransformation(crs(4326), crs(32600 + zone))
        columns = ("ABCDEFGH", "JKLMNPQR", "STUVWXYZ")[(zone - 1) % 3]
        for w, s, e, n in provinces().values():
            west, east = max(w, zone * 6 - 186), min(e, zone * 6 - 180)
            if west >= east:
                continue
            # Nominal squares are 100 km, source files overlap by ~9.8 km.
            pts = [(x, y) for x in np.linspace(west, east, math.ceil((east-west)*25)+1)
                   for y in np.linspace(s, n, math.ceil((n-s)*25)+1)]
            for (_, lat), (x, y, _) in zip(pts, transform.TransformPoints(pts)):
                col, row = int(x // 100000), int(y // 100000)
                letter = "ABCDEFGHJKLMNPQRSTUV"[(row + (5 if zone % 2 == 0 else 0)) % 20]
                band = "S" if lat < 40 else "T"
                cells.setdefault((zone, col, row), set()).add(
                    f"{zone}/{band}/{columns[col-1]}{letter}")
    return [sorted(c) for c in cells.values()]


def digest(data):
    return hashlib.sha256(data).hexdigest()


def fetch(cache, key, *, limit=8_000_000, expected=None):
    """Use a content-checked cache, never an API key or a billing project."""
    filename = cache / digest(key.encode())
    if filename.exists():
        data = filename.read_bytes()
    else:
        for attempt in range(3):
            try:
                with urllib.request.urlopen(BASE + key, timeout=30) as response:
                    data = response.read(limit + 1)
                    if len(data) > limit or len(data) != int(
                            response.headers.get("Content-Length", len(data))):
                        raise ValueError("Unexpected length")
                with tempfile.NamedTemporaryFile(dir=cache, delete=False) as temp:
                    temp.write(data)
                os.replace(temp.name, filename)
                break
            except OSError:
                if attempt == 2:
                    raise
                time.sleep(2 ** attempt)
    if expected is not None and digest(data) != expected:
        raise ValueError(f"Source hash changed: {key}")
    return data


def candidates(cache, tile, window):
    prefix = f"L2/tiles/{tile}/{window}"
    listing = ET.fromstring(fetch(cache, f"?prefix={prefix}&delimiter=/&max-keys=40"))
    if listing.findtext("{*}IsTruncated") != "false":
        raise ValueError(f"Truncated discovery for {prefix}")
    return [node.text for node in listing.findall("{*}CommonPrefixes/{*}Prefix")
            if node.text.endswith(".SAFE/")]


def describe(cache, path):
    data = ET.fromstring(fetch(cache, path + "MTD_MSIL2A.xml"))
    image = next(x.text for x in data.iter()
                 if x.tag.endswith("IMAGE_FILE") and x.text.endswith("_TCI_60m"))
    def percent(name):
        value = float(data.findtext(".//{*}" + name))
        if not 0 <= value <= 100:
            raise ValueError(name)
        return round(value, 4)
    return {"image": path + image + ".jp2",
            "cloud": percent("Cloud_Coverage_Assessment"),
            "blank": percent("NODATA_PIXEL_PERCENTAGE")}


def score(scene):
    return 100 - (100 - scene["cloud"]) * (100 - scene["blank"]) / 100


def best_scenes(cache, tiles):
    choices = []
    for window in (f"S2C_MSIL2A_{YEAR}08", f"S2B_MSIL2A_{YEAR}07",
                   f"S2C_MSIL2A_{YEAR}07"):
        for tile in tiles:
            for path in candidates(cache, tile, window):
                try:
                    item = describe(cache, path)
                except urllib.error.HTTPError as error:
                    if error.code == 404:
                        continue
                    raise
                choices.append(item)
                if score(item) < 0.4 and not item["blank"]:
                    break
            if choices:
                break
        if choices and min(map(score, choices)) < 4:
            break
    return sorted(choices, key=score)


def discover(cache):
    cells = tile_grid()
    print(f"Inspecting {len(cells)} grid squares", flush=True)
    result = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=7) as pool:
        futures = {pool.submit(best_scenes, cache, c): c for c in cells}
        for job in concurrent.futures.as_completed(futures):
            tiles = futures[job]
            items = job.result()
            result[tiles[0]] = items
            print(len(result), tiles, len(items), round(score(items[0]), 1)
                  if items else "NONE", flush=True)
            (cache / "candidates.json").write_text(json.dumps(result, sort_keys=True))
    return result



def ranked_paths(choices):
    """Look for a complementary orbit before more captures on the same path."""
    first = choices[0]
    yield first
    if first["blank"] < 0.001 and first["cloud"] < 1.25:
        return
    def orbit(c):
        return re.search(r"_R(\d{3})_", c["image"]).group(1)
    other = [v for v in choices if orbit(v) != orbit(first)]
    extra = choices[1:3]
    if other and first["blank"] > 0:
        extra = [other[0], *extra]
    yield from extra


def source(cache, path, expected):
    if not re.fullmatch(r"L2/tiles/\d\d/[ST]/[A-Z]{2}/S2[ABC]_MSIL2A_"
                        rf"{YEAR}[\w.]+\.SAFE/GRANULE/[\w]+/IMG_DATA/R60m/"
                        r"T\w+_(TCI|SCL)_60m.jp2", path):
        raise ValueError(path)
    data = fetch(cache, path, expected=expected)
    ds = gdal.Open(str(cache / digest(path.encode())))
    transform = ds.GetGeoTransform()
    epsg = int(ds.GetSpatialRef().GetAuthorityCode(None))
    if ((ds.RasterXSize, ds.RasterYSize) != (1830, 1830)
            or transform[1::4] != (60, -60)
            or epsg != 32600 + int(path.split("/")[2])):
        raise ValueError("Unexpected Sentinel grid: " + path)
    return ds.ReadAsArray(), (epsg, transform), digest(data)


def merge_tile(cache, choices, *, pinned):
    """Fill orbital gaps and replace flagged clouds with genuine observations."""
    if not choices:
        raise ValueError("No imagery for grid square")
    selected = []
    # Zero is missing, 80 is cloud/shadow and 255 is a clear observation.
    quality = np.zeros((1830, 1830), np.uint8)
    pixels = np.zeros((3, 1830, 1830), np.uint8)
    grid = None
    seen = set()
    for scene in choices if pinned else ranked_paths(choices):
        path = scene["image"]
        if path in seen:
            continue
        seen.add(path)
        scl, geo, scl_hash = source(cache, path.replace("_TCI_", "_SCL_"),
                                   scene.get("scl_sha256"))
        if grid is None:
            grid = geo
        if grid != geo:
            raise ValueError(f"Mismatched grids: {path}")
        # SCL 0 no data, 1 saturated/defective, 3 shadow, 8/9 cloud, 10 cirrus.
        rank = np.array([0, 0, 255, 80, 255, 255, 255, 255, 80, 80, 80, 255],
                        dtype=np.uint8)[scl]
        improve = rank > quality
        if not pinned and selected and not np.any((quality == 0) & improve):
            if np.count_nonzero(improve) < 0.003 * quality.size:
                continue
        rgb, rgb_geo, rgb_hash = source(cache, path, scene.get("sha256"))
        if rgb_geo != grid or rgb.shape != pixels.shape:
            raise ValueError("Invalid true-colour image: " + path)
        np.copyto(pixels, rgb, where=improve[None, :, :])
        quality[improve] = rank[improve]
        selected.append({**scene, "scl_sha256": scl_hash, "sha256": rgb_hash})
        if not pinned and np.all(quality) and np.mean(quality < 255) < 0.005:
            break
    tile = choices[0]["image"].split("/")[2:5]
    target = cache / ("".join(tile) + ".tif")
    out = gdal.GetDriverByName("GTiff").Create(
        str(target), 1830, 1830, 4, gdal.GDT_Byte,
        options=["TILED=YES", "PHOTOMETRIC=RGB", "ALPHA=YES"])
    out.SetGeoTransform(grid[1])
    out.SetProjection(crs(grid[0]).ExportToWkt())
    for i in range(3):
        out.GetRasterBand(i+1).WriteArray(pixels[i])
    out.GetRasterBand(4).WriteArray(quality)
    out = None
    return target, selected, round(100 * np.mean(quality == 0), 4)


def prepare(cache, groups, pinned):
    selected = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        futures = {pool.submit(merge_tile, cache, choices, pinned=pinned): key
                   for key, choices in sorted(groups.items())}
        for job in concurrent.futures.as_completed(futures):
            key = futures[job]
            target, scenes, missing = job.result()
            selected[key] = scenes
            print(f"{len(selected)} {target.name} {len(scenes)} scenes, "
                  f"{missing}% blank", flush=True)
            if not pinned:
                (cache / "selected.json").write_text(json.dumps(selected,
                                                                 sort_keys=True))
    return selected


def web_grid(bbox, slug):
    """Edges correspond exactly to the atlas Web Mercator rectangle."""
    w, s, e, n = bbox
    to_web = osr.CoordinateTransformation(crs(4326), crs(3857))
    x0, y0, _ = to_web.TransformPoint(w, s)
    x1, y1, _ = to_web.TransformPoint(e, n)
    step = 60 / math.cos(math.radians((s+n)/2))
    limit = MAX_SIDE if slug == "mersin" else 1500
    pixel = max(step, (x1-x0) / limit, (y1-y0) / limit)
    return (x0, y0, x1, y1), round((x1-x0)/pixel), round((y1-y0)/pixel)


def city_mask(slug, image):
    """Use the detailed city outline, not its smaller overview polygon."""
    source = json.loads((ASSETS / f"geo/cities/{slug}.geojson").read_text())
    features = ogr.GetDriverByName("Memory").CreateDataSource("")
    layer = features.CreateLayer("city", crs(3857))
    to_web = osr.CoordinateTransformation(crs(4326), crs(3857))
    for row in source["features"]:
        feature = ogr.Feature(layer.GetLayerDefn())
        geometry = ogr.CreateGeometryFromJson(json.dumps(row["geometry"]))
        geometry.Transform(to_web)
        feature.SetGeometry(geometry)
        if layer.CreateFeature(feature):
            raise ValueError(slug)
    mask = gdal.GetDriverByName("MEM").Create("", image.RasterXSize, image.RasterYSize)
    mask.SetProjection(image.GetProjection())
    mask.SetGeoTransform(image.GetGeoTransform())
    gdal.RasterizeLayer(mask, [1], layer, burn_values=[1], options=["ALL_TOUCHED=TRUE"])
    return mask.ReadAsArray().astype(bool)


def zone_mosaics(cache, groups):
    """Assemble the native 60 m grid for each UTM zone without resampling."""
    paths = tile_paths(cache, groups)
    return {
        zone: gdal.BuildVRT("", sorted(str(p) for p in paths
                                      if p.name.startswith(str(zone))))
        for zone in sorted({int(p.name[:2]) for p in paths})
    }


def project_rectangle(src, bounds, width, height):
    """Reproject using exact GDAL coordinates on a fine bilinear mesh.

    The input is already a regular UTM grid. Reading only the intersection
    of this province and its zone avoids materialising a national mosaic.
    Mesh nodes include both edges of the image. Reject any sub-cell whose
    centre is off by more than 1/20 native pixel (3 m).
    """
    west, south, east, north = bounds
    tx = osr.CoordinateTransformation(crs(3857), src.GetSpatialRef())
    origin_x, dx, _, origin_y, _, dy = src.GetGeoTransform()
    xs = list(range(0, width, 40)) + [width]
    ys = list(range(0, height, 40)) + [height]
    def grid(xx, yy):
        pts = tx.TransformPoints([
            (west + (east-west)*x/width, north - (north-south)*y/height)
            for y in yy for x in xx
        ])
        arr = np.array(pts)[:, :2].reshape(len(yy), len(xx), 2)
        return (arr - (origin_x, origin_y)) / (dx, dy)
    corners = grid(xs, ys)
    mid = grid([(x+y)/2 for x,y in zip(xs, xs[1:])],
               [(x+y)/2 for x,y in zip(ys, ys[1:])])
    estimate = (corners[1:, 1:] + corners[1:, :-1] +
                corners[:-1, 1:] + corners[:-1, :-1]) / 4
    if np.max(np.abs(mid - estimate)) > 0.05:
        raise ValueError("Projection failed the 3 m accuracy bound")
    x0, y0 = np.maximum(0, np.floor(corners.min(axis=(0, 1))).astype(int)-2)
    x1, y1 = np.minimum((src.RasterXSize, src.RasterYSize),
                        np.ceil(corners.max(axis=(0, 1))).astype(int)+2)
    if x1 <= x0 or y1 <= y0:
        return None
    corners -= (x0, y0)
    nodes = corners.tolist()
    mesh = [
        ((x, y, xs[i+1], ys[j+1]), tuple(
            nodes[j][i] + nodes[j+1][i] + nodes[j+1][i+1] + nodes[j][i+1]))
        for j, y in enumerate(ys[:-1]) for i, x in enumerate(xs[:-1])
    ]
    crop = src.ReadAsArray(int(x0), int(y0), int(x1-x0), int(y1-y0))
    original = Image.fromarray(crop.transpose(1, 2, 0))
    return np.asarray(original.transform((width, height), Image.Transform.MESH,
                                         mesh, resample=Image.Resampling.BILINEAR))


def render(slug, bbox, sources):
    bounds, width, height = web_grid(bbox, slug)
    pixels = np.zeros((height, width, 4), dtype=np.uint8)
    for zone, src in sources.items():
        if bbox[0] > zone * 6 - 179 or bbox[2] < zone * 6 - 187:
            continue
        candidate = project_rectangle(src, bounds, width, height)
        if candidate is not None:
            np.copyto(pixels, candidate, where=candidate[:, :, 3:] > pixels[:, :, 3:])
    w, s, e, n = bounds
    ds = gdal.GetDriverByName("MEM").Create("", width, height)
    ds.SetGeoTransform((w, (e-w)/width, 0, n, 0, (s-n)/height))
    ds.SetProjection(crs(3857).ExportToWkt())
    footprint = city_mask(slug, ds)
    if not footprint.any():
        raise ValueError("Empty province: " + slug)
    uncovered = pixels[:, :, 3] == 0
    if np.any(uncovered):
        rows, cols = np.where(uncovered)
        raise ValueError(f"{slug}: missing {len(rows)} pixels, "
                         f"{np.sum(footprint & uncovered)} in province, "
                         f"range {(int(min(cols)), int(min(rows)), int(max(cols)), int(max(rows)))}")
    image = Image.fromarray(pixels[:, :, :3])
    metrics = {"width": width, "height": height, "land_pixels": int(footprint.sum()),
               "uncovered": 0,
               "flagged_pixels": int(np.sum((pixels[:, :, 3] < 200) & footprint))}
    return image, metrics


def encode(image, quality):
    from io import BytesIO
    stream = BytesIO()
    image.save(stream, format="JPEG", quality=quality, subsampling=2, optimize=True)
    return stream.getvalue()


def tile_paths(cache, groups):
    return {cache / ("".join(row[0]["image"].split("/")[2:5]) + ".tif")
            for row in groups.values()}


def produce(cache, groups, target):
    sources = zone_mosaics(cache, groups)
    outputs = {}
    for slug, bbox in provinces().items():
        image, metrics = render(slug, bbox, sources)
        data = encode(image, 69 if slug == "mersin" else 60)
        outputs[slug] = {**metrics, "bytes": len(data), "sha256": digest(data)}
        (target / f"{slug}.jpg").write_bytes(data)
        print(f"{slug}: {len(data)} bytes", flush=True)
    size = sum(x["bytes"] for x in outputs.values())
    if len(outputs) != 81 or size > MAX_PACKAGE:
        raise ValueError(f"Package count/size exceeded: {len(outputs)}, {size}")
    return outputs


def verify_terms(cache, scenes):
    """Check the supplied INSPIRE constraints on every selected product."""
    def check(scene):
        path = scene["image"].split("/GRANULE/")[0] + "/INSPIRE.xml"
        data = fetch(cache, path, limit=250_000, expected=scene.get("inspire_sha256"))
        xml = ET.fromstring(data)
        for field, term in (("useLimitation", "no conditions apply"),
                            ("otherConstraints", "no limitations")):
            values = [node.text.strip().lower()
                      for node in xml.findall(f".//{{*}}{field}/{{*}}CharacterString")]
            if values != [term]:
                raise ValueError(f"{path}: review {field} {values}")
        scene["inspire_sha256"] = digest(data)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(check, (scene for rows in scenes.values() for scene in rows)))


def manifest(scenes, outputs):
    return {
        "source": BASE,
        "attribution": f"Contains modified Copernicus Sentinel data ({YEAR})",
        "resolution_m": 60,
        "projection": "EPSG:3857",
        "atlas_sha256": digest(ATLAS.read_bytes()),
        "scenes": scenes,
        "outputs": outputs,
    }


def publish(staging, data, write_manifest):
    outputs = data["outputs"]
    if set(outputs) != set(provinces()):
        raise ValueError("Not all provinces rendered")
    if sum(o["bytes"] for o in outputs.values()) > MAX_PACKAGE:
        raise ValueError("Satellite assets exceed 35 MiB")
    for slug, metrics in outputs.items():
        raw = (staging / f"{slug}.jpg").read_bytes()
        if (len(raw) != metrics["bytes"] or digest(raw) != metrics["sha256"]
                or metrics["uncovered"]):
            raise ValueError(f"{slug}: invalid output")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for slug in outputs:
        shutil.copyfile(staging / f"{slug}.jpg", OUTPUT / f"{slug}.jpg")
    if write_manifest:
        MANIFEST.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", required=True, type=Path,
                        help="Dedicated scratch directory with at least 4 GiB available")
    parser.add_argument("--discover", action="store_true",
                        help="Select new Sentinel scenes and replace the pinned manifest")
    args = parser.parse_args()
    cache = args.cache.resolve()
    if cache.is_relative_to(ROOT):
        parser.error("Keep downloaded source data outside this repository")
    cache.mkdir(parents=True, exist_ok=True)
    if args.discover:
        groups = prepare(cache, discover(cache), pinned=False)
        groups = {"/".join(rows[0]["image"].split("/")[2:5]): rows
                  for rows in groups.values()}
        verify_terms(cache, groups)
    else:
        pinned = json.loads(MANIFEST.read_text())
        if pinned["source"] != BASE or pinned["atlas_sha256"] != digest(ATLAS.read_bytes()):
            raise ValueError("Source or atlas changed, review before refreshing")
        groups = pinned["scenes"]
        verify_terms(cache, groups)
        if prepare(cache, groups, pinned=True) != groups:
            raise ValueError("Pinned source mismatch")
    used = sum(p.stat().st_size for p in cache.iterdir()
               if re.fullmatch("[a-f0-9]{64}", p.name))
    if used > MAX_TRANSFER:
        raise ValueError(f"Compressed source cache exceeds budget: {used}")
    with tempfile.TemporaryDirectory(dir=cache) as work:
        staging = Path(work)
        data = manifest(groups, produce(cache, groups, staging))
        if not args.discover and data != pinned:
            raise ValueError("Output differs from pinned images. Check GDAL and Pillow versions.")
        publish(staging, data, args.discover)


if __name__ == "__main__":
    main()

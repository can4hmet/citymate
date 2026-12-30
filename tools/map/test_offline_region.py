"""Synthetic MapLibre SQLite exports. No network or shipping fixtures."""

import gzip
import hashlib
import io
import json
import sqlite3
import tempfile
import unittest
import zlib
from contextlib import closing
from pathlib import Path

from mapbox_vector_tile import encode
from PIL import Image

from offline_coverage import coverage
from offline_region import glyph_urls, inspect_region


ASSETS = Path(__file__).resolve().parents[2] / "app/assets"
STYLE_URL = "https://example.org/style.json"
TEMPLATE = "https://example.org/{z}/{x}/{y}.pbf"
ONE = {(6, 37, 25)}
PLACE = dict(name="place", features=[
    dict(geometry="POINT(20 20)", properties={"name": "Mersin"}),
    dict(geometry="POINT(25 25)", properties={"name": "Tarsus"}),
])
ROADS = dict(name="transportation", features=[
    dict(geometry="LINESTRING(20 20, 25 25)", properties={"class": "primary"}),
])
MVT = encode([PLACE, ROADS])


def _varint(i):
    return bytes([i]) if i < 128 else bytes([128 | (i & 127), i >> 7])


def _resources():
    raw = (ASSETS / "map/openfreemap_base.json").read_bytes()
    style = json.loads(raw)
    yield STYLE_URL, 1, raw
    source = {"tiles": [TEMPLATE], "minzoom": 0, "maxzoom": 14}
    yield style["sources"]["openmaptiles"]["url"], 2, json.dumps(source).encode()
    for url in sorted(glyph_urls(style)):
        span = url.rsplit("/", 1)[1].removesuffix(".pbf").encode()
        stack = b"\x0a\x11Noto Sans Regular\x12" + bytes([len(span)]) + span
        low, high = map(int, span.split(b"-"))
        for code in map(ord, "ÇĞİÖŞÜçğıöşü"):
            if low <= code <= high:
                glyph = b"\x08" + _varint(code) + b"\x12\x31" + b"\xff" * 49
                glyph += b"\x18\x01\x20\x01\x28\x00\x30\x00\x38\x01"
                stack += b"\x1a" + _varint(len(glyph)) + glyph
        yield url, 4, b"\x0a" + _varint(len(stack)) + stack
    for scale, suffix in [(1, ""), (2, "@2x")]:
        url = style["sprite"] + suffix
        image = io.BytesIO()
        Image.new("RGBA", (scale, scale), "white").save(image, "PNG")
        yield url + ".png", 5, image.getvalue()
        icon = dict(x=0, y=0, width=scale, height=scale, pixelRatio=scale)
        yield url + ".json", 6, json.dumps({"circle-11": icon}).encode()


def make_export(path, tiles):
    definition = dict(style_url=STYLE_URL,
                      bounds=[36.020062, 32.5575, 37.435639, 35.151431],
                      min_zoom=6.0, max_zoom=12.0, pixel_ratio=1.0,
                      include_ideographs=False)
    with closing(sqlite3.connect(path)) as db, db:
        db.executescript("""
            PRAGMA user_version=6;
            CREATE TABLE regions(id INTEGER PRIMARY KEY, definition TEXT, description BLOB);
            CREATE TABLE resources(id INTEGER PRIMARY KEY, url TEXT, kind INTEGER,
                                   data BLOB, compressed INTEGER);
            CREATE TABLE tiles(id INTEGER PRIMARY KEY, url_template TEXT, pixel_ratio INTEGER,
                               x INTEGER, y INTEGER, z INTEGER, data BLOB, compressed INTEGER);
            CREATE TABLE region_resources(region_id INTEGER, resource_id INTEGER);
            CREATE TABLE region_tiles(region_id INTEGER, tile_id INTEGER);
        """)
        db.execute("INSERT INTO regions VALUES(1,?,NULL)", (json.dumps(definition),))
        size = 0
        for i, (url, kind, data) in enumerate(_resources(), 1):
            db.execute("INSERT INTO resources VALUES(?,?,?,?,0)", (i, url, kind, data))
            db.execute("INSERT INTO region_resources VALUES(1,?)", (i,))
            size += len(data)
        packed = zlib.compress(MVT)
        for i, (z, x, y) in enumerate(sorted(tiles), 1):
            db.execute("INSERT INTO tiles VALUES(?,?,1,?,?,?,?,1)",
                       (i, TEMPLATE, x, y, z, packed))
            db.execute("INSERT INTO region_tiles VALUES(1,?)", (i,))
    return size + len(tiles) * len(packed), size + len(tiles) * len(MVT)


class OfflineRegionTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.path = Path(work.name) / "region.db"

    def test_entire_mersin_rectangle_file_and_resource_sizes(self):
        _, tiles = coverage(ASSETS / "geo/cities/mersin.geojson")
        self.assertEqual(len(tiles), 871)
        stored, decoded = make_export(self.path, tiles)
        raw = self.path.read_bytes()
        report = inspect_region(self.path, tiles)
        self.assertEqual(report["database_bytes"], len(raw))
        self.assertEqual(report["gzip_bytes"], len(gzip.compress(raw, compresslevel=6, mtime=0)))
        self.assertEqual(report["payload_bytes"], stored)
        self.assertEqual(report["decoded_bytes"], decoded)
        self.assertEqual(report["sha256"], hashlib.sha256(raw).hexdigest())
        self.assertEqual(self.path.read_bytes(), raw)

    def test_glyph_paths_cover_turkish_and_use_url_encoding(self):
        urls = [url for url, kind, _ in _resources() if kind == 4]
        self.assertEqual(len(urls), 97)
        for span in ("0-255", "256-511"):
            self.assertIn(f"https://tiles.openfreemap.org/fonts/Noto%20Sans%20Regular/{span}.pbf",
                          urls)

    def test_rejects_incomplete_or_inconsistent_region(self):
        make_export(self.path, ONE)
        inspect_region(self.path, ONE)
        original = self.path.read_bytes()
        for sql in [
            "PRAGMA user_version=5",
            "UPDATE regions SET definition='{}'",
            "INSERT INTO regions SELECT 2,definition,NULL FROM regions",
            "UPDATE regions SET definition=replace(definition,'12.0','13.0')",
            "DELETE FROM region_tiles",
            "DELETE FROM tiles",
            "UPDATE tiles SET x=39",
            "UPDATE tiles SET url_template='https://example.org/wrong'",
            "UPDATE tiles SET data=X'010203'",
            "UPDATE tiles SET data=X'FF',compressed=0",
            f"UPDATE tiles SET data=X'{encode([PLACE]).hex()}',compressed=0",
            f"UPDATE tiles SET data=X'{encode([ROADS]).hex()}',compressed=0",
            f"UPDATE tiles SET data=X'{MVT.replace(b'Tarsus', b'Adana!').hex()}',compressed=0",
            "INSERT INTO region_tiles VALUES(1,1)",
            "INSERT INTO tiles SELECT 2,url_template,1,x,y,z,data,compressed FROM tiles",
            "DELETE FROM resources WHERE id=3",
            "DELETE FROM region_resources WHERE resource_id=1",
            "INSERT INTO region_resources VALUES(1,1)",
            "UPDATE resources SET url='https://example.org/wrong' WHERE id=2",
            "UPDATE resources SET data=CAST(replace(data, 'transportation', 'other') "
            "AS BLOB) WHERE kind=1",
            "UPDATE resources SET data=X'7B7D' WHERE kind=1",
            "UPDATE resources SET data=X'7B7D' WHERE kind=2",
            "UPDATE resources SET data=X'FF' WHERE kind=4",
            "UPDATE resources SET data=CAST(replace(data,X'08C701',X'08C801') AS BLOB) "
            "WHERE kind=4 AND url LIKE '%/0-255.pbf'",
            "UPDATE resources SET data=X'FF' WHERE kind=5",
            "UPDATE resources SET data=X'7B7D' WHERE kind=6",
        ]:
            with self.subTest(sql=sql):
                self.path.write_bytes(original)
                with closing(sqlite3.connect(self.path)) as db, db:
                    db.execute(sql)
                with self.assertRaises(ValueError):
                    inspect_region(self.path, ONE)

    def test_glyph_id_alone_and_wrong_bitmap_size_are_not_drawable(self):
        make_export(self.path, ONE)
        with closing(sqlite3.connect(self.path)) as db:
            key, raw = db.execute(
                "SELECT id,data FROM resources WHERE url LIKE '%/0-255.pbf'"
            ).fetchone()
            for replacement in (b"\x40\x01", b"\x18\x02"):
                # Drop the width field or make it incompatible with the 7x7 bitmap.
                changed = raw.replace(b"\x18\x01", replacement)
                self.assertNotEqual(raw, changed)
                with db:
                    db.execute("UPDATE resources SET data=? WHERE id=?", (changed, key))
                with self.subTest(replacement=replacement), self.assertRaises(ValueError):
                    inspect_region(self.path, ONE)

    def test_rejects_sqlite_sidecars_and_non_database(self):
        make_export(self.path, ONE)
        for suffix in ("-wal", "-shm", "-journal"):
            with self.subTest(suffix=suffix):
                sidecar = self.path.with_name(self.path.name + suffix)
                sidecar.write_bytes(b"pending")
                with self.assertRaises(ValueError):
                    inspect_region(self.path, ONE)
                sidecar.unlink()
        self.path.write_bytes(b"not sqlite")
        with self.assertRaises(ValueError):
            inspect_region(self.path, ONE)

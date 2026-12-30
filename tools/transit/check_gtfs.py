#!/usr/bin/env python3
"""Read-only preflight for a dated, fixed-schedule Mersin bus GTFS ZIP.

Usage: python3 tools/transit/check_gtfs.py feed.zip --date 2026-07-06
Repeat --date for up to 14 local GTFS service days. A pass is not permission to publish.
Only aggregate statistics leave the reader. Nothing is extracted or imported.
"""
import argparse
from collections import defaultdict
import csv
from datetime import date
from itertools import islice
import hashlib
import io
import json
import math
from pathlib import Path
import re
import zipfile
import zlib

from shapely.errors import ShapelyError

if __package__:
    from .mersin import check_route
else:
    from mersin import check_route


MAX_UNPACKED = 512 * 1024**2
MAX_ARCHIVE = 128 * 1024**2
MAX_ROWS = 3_000_000
MAX_DAYS = 14
WEEK = "monday tuesday wednesday thursday friday saturday sunday".split()
TABLES = {"agency", "routes", "trips", "stops", "stop_times", "shapes",
          "calendar", "calendar_dates", "feed_info"}


class Invalid(ValueError):
    pass


def require(condition, message):
    if not condition:
        raise Invalid(message)


def archive_files(archive):
    files = {}
    entries = archive.infolist()
    require(len(entries) <= 128 and sum(m.file_size for m in entries) <= MAX_UNPACKED,
            "Arşiv üye sayısı veya açılmış boyut sınırını aşıyor.")
    for item in entries:
        name = item.filename
        require(not (item.flag_bits & 1 or name.startswith("/") or "\\" in name
                     or ".." in name.split("/")), "Geçersiz veya şifreli ZIP girdisi.")
        if item.is_dir():
            continue
        basename = name.split("/")[-1].lower()
        require(basename not in files, "Tekrarlanan ZIP dosya adı.")
        files[basename] = item
    require("frequencies.txt" not in files, "Sıklık tabanlı tarife bu kontrolde desteklenmiyor.")
    roots = {m.filename.rpartition("/")[0] for key, m in files.items()
             if key in {t + ".txt" for t in TABLES}}
    require(len(roots) == 1, "Tek bir GTFS klasörü gerekli.")
    return files


def rows(archive, files, counts, name, columns):
    filename = name + ".txt"
    require(filename in files, f"{filename} eksik.")
    counts[name] = 0
    with archive.open(files[filename]) as stream, io.TextIOWrapper(
            stream, encoding="utf-8-sig", newline="") as text:
        reader = csv.reader(text, strict=True)
        fields = next(reader, [])
        require(fields and all(fields) and len(fields) == len(set(fields))
                and set(columns.split()) <= set(fields), f"{filename} başlığı geçersiz.")
        for values in reader:
            where = f"{filename}:{reader.line_num}"
            require(len(values) == len(fields) and not any("\x00" in s for s in values),
                    f"{where} sütun sayısı veya karakter geçersiz.")
            counts[name] += 1
            require(counts[name] <= MAX_ROWS, f"{filename} satır sınırını aşıyor.")
            yield dict(zip(fields, values)), where
    require(counts[name], f"{filename} boş.")


def day_of(value, where):
    require(re.fullmatch(r"[0-9]{8}", value), f"{where} tarih biçimi geçersiz.")
    try:
        return date(int(value[:4]), int(value[4:6]), int(value[6:]))
    except ValueError as error:
        raise Invalid(f"{where} tarih geçersiz.") from error


def clock(value, where):
    require(re.fullmatch(r"[0-9]{1,2}:[0-5][0-9]:[0-5][0-9]", value),
            f"{where} saat geçersiz.")
    hour, minute, second = map(int, value.split(":"))
    return hour * 3600 + minute * 60 + second


def show_clock(seconds):
    return f"{seconds // 3600:02}:{seconds // 60 % 60:02}:{seconds % 60:02}"


def number(value, where):
    require(re.fullmatch(r"[0-9]{1,10}", value), f"{where} tam sayı geçersiz.")
    return int(value)


def unique(index, key, where):
    require(key.strip() and key not in index, f"{where} boş veya mükerrer kimlik.")


def coordinate(row, prefix, where):
    try:
        lat, lon = (float(row[prefix + axis]) for axis in ("lat", "lon"))
    except ValueError as error:
        raise Invalid(f"{where} koordinat sayısal değil.") from error
    require(math.isfinite(lat) and math.isfinite(lon) and -90 <= lat <= 90
            and -180 <= lon <= 180, f"{where} koordinat aralık dışında.")
    return lat, lon


def service_calendar(read, files, days, report):
    # A bit per requested day avoids retaining a copy of the timetable per date.
    bits = {day: 1 << index for index, day in enumerate(days)}
    exceptions = {day: {"added": 0, "removed": 0} for day in days}
    masks = {}
    first, last = date.max, date.min
    if "calendar.txt" in files:
        for row, at in read("calendar", "service_id start_date end_date " + " ".join(WEEK)):
            key = row["service_id"]
            unique(masks, key, at)
            start, end = day_of(row["start_date"], at), day_of(row["end_date"], at)
            require(start <= end and all(row[d] in ("0", "1") for d in WEEK),
                    f"{at} tarih aralığı veya gün bayrakları geçersiz.")
            first, last = min(first, start), max(last, end)
            masks[key] = sum(bit for day, bit in bits.items()
                             if start <= day <= end and row[WEEK[day.weekday()]] == "1")
    if "calendar_dates.txt" in files:
        seen, removed = set(), set()
        for row, at in read("calendar_dates", "service_id date exception_type"):
            key, kind = row["service_id"], row["exception_type"]
            when = day_of(row["date"], at)
            require(key.strip() and (key, when) not in seen and kind in ("1", "2"),
                    f"{at} takvim istisnası geçersiz veya mükerrer.")
            seen.add((key, when))
            if kind == "1":
                masks.setdefault(key, 0)
                first, last = min(first, when), max(last, when)
            else:
                removed.add(key)
            if when in bits:
                if kind == "1":
                    masks[key] |= bits[when]
                    exceptions[when]["added"] += 1
                else:
                    # A date-only service may be declared later in the file.
                    if key in masks:
                        masks[key] &= ~bits[when]
                    exceptions[when]["removed"] += 1
        require(removed <= masks.keys(), "calendar_dates.txt bilinmeyen hizmeti kaldırıyor.")
    require(masks, "calendar.txt veya ek hizmet içeren calendar_dates.txt gerekli.")
    report["calendar_range"] = {"start": first.isoformat(), "end": last.isoformat()}
    if "feed_info.txt" in files:
        for row, at in read("feed_info", ""):
            require(report["counts"]["feed_info"] == 1, f"{at} birden fazla yayın bilgisi.")
            # GTFS feed_info can explicitly assert no service before or
            # after the calendar. Override only the bounds that are given.
            if row.get("feed_start_date"):
                first = day_of(row["feed_start_date"], at)
            if row.get("feed_end_date"):
                last = day_of(row["feed_end_date"], at)
            require(first <= last, f"{at} yayın dönemi geçersiz.")
    report["effective_range"] = {"start": first.isoformat(), "end": last.isoformat()}
    for day, item in zip(days, report["days"]):
        item["exceptions"] = exceptions[day]
        item["status"] = "no_service" if first <= day <= last else "outside_period"
    return masks


class Departures:
    """Aggregate scheduled runs without storing lists of departure times."""

    def __init__(self):
        self.count = 0
        self.first = math.inf
        self.last = -1
        self.stops = set()

    def add(self, seconds, stop_ids):
        self.count += 1
        self.first = min(self.first, seconds)
        self.last = max(self.last, seconds)
        self.stops.update(stop_ids)

    def summary(self):
        return {"trips": self.count, "stops": len(self.stops),
                "first_departure": show_clock(self.first),
                "last_departure": show_clock(self.last)}


def summarize(item, bit, masks, runs):
    if item["status"] == "outside_period":
        return
    routes, shapes, services = set(), set(), set()
    totals = Departures()
    groups = defaultdict(Departures)
    for (shape, stop_ids), trips in runs.items():
        for ref, direction, service, departure in trips:
            if masks[service] & bit:
                routes.add(ref)
                shapes.add(shape)
                services.add(service)
                totals.add(departure, stop_ids)
                groups[ref, direction].add(departure, stop_ids)
    if totals.count:
        item["status"] = "active"
        item["active"] = dict(totals.summary(), routes=len(routes),
                              shapes=len(shapes), services=len(services))
        item["directions"] = [
            dict(groups[ref, direction].summary(), route_ref=ref,
                 direction_id=int(direction) if direction else None)
            for ref, direction in sorted(groups)
        ]


def inspect_feed(archive, days, report):
    files = archive_files(archive)
    counts, warnings = report["counts"], report["warnings"]
    extras = set(files) - {name + ".txt" for name in TABLES}
    if extras:
        warnings.append(f"{len(extras)} ek dosya teknik kontrol kapsamı dışında.")

    def read(table, fields):
        return rows(archive, files, counts, table, fields)

    masks = service_calendar(read, files, days, report)
    agencies = set()
    for row, at in read("agency", "agency_name agency_url agency_timezone"):
        key = row.get("agency_id", "")
        require(key not in agencies and row["agency_name"].strip() and row["agency_url"].strip()
                and row["agency_timezone"] == "Europe/Istanbul", f"{at} işletmeci veya saat dilimi geçersiz.")
        agencies.add(key)
    require(len(agencies) == 1 or "" not in agencies, "Çoklu işletmecide agency_id gerekli.")
    routes, refs = {}, {}
    for row, at in read("routes", "route_id route_type"):
        key, agency = row["route_id"], row.get("agency_id", "")
        unique(routes, key, at)
        require((not agency and len(agencies) == 1) or agency in agencies, f"{at} işletmeci tanımsız.")
        require(row.get("route_short_name", "").strip() or row.get("route_long_name", "").strip(),
                f"{at} hat adı eksik.")
        routes[key] = number(row["route_type"], at)
        refs[key] = at
    counts["bus_routes"] = sum(kind == 3 for kind in routes.values())
    require(counts["bus_routes"], "route_type=3 otobüs hattı yok.")
    if counts["bus_routes"] != len(routes):
        warnings.append("Etkin sefer hesabı yalnızca route_type=3 hatlarını içerir.")

    stops, station_ids = {}, set()
    for row, at in read("stops", "stop_id stop_name stop_lat stop_lon"):
        key = row["stop_id"]
        unique(stops, key, at)
        require(row["stop_name"].strip(), f"{at} durak adı eksik.")
        stops[key] = coordinate(row, "stop_", at)
        if row.get("location_type", "") not in ("", "0"):
            station_ids.add(key)
    shapes = defaultdict(dict)
    for row, at in read("shapes", "shape_id shape_pt_sequence shape_pt_lat shape_pt_lon"):
        key = row["shape_id"]
        sequence = number(row["shape_pt_sequence"], at)
        require(key.strip() and sequence not in shapes[key], f"{at} şekil sırası geçersiz veya mükerrer.")
        shapes[key][sequence] = coordinate(row, "shape_pt_", at)
    require(all(len(set(points.values())) >= 2 for points in shapes.values()),
            "shapes.txt her geometri için en az iki farklı nokta gerektirir.")
    ordered_shapes = {k: [points[i] for i in sorted(points)] for k, points in shapes.items()}
    del shapes
    counts["unique_shapes"] = len(ordered_shapes)

    trips = {}
    used = defaultdict(set)
    for row, at in read("trips", "trip_id route_id service_id shape_id"):
        key, route, service, shape = (row[x] for x in ("trip_id", "route_id", "service_id", "shape_id"))
        unique(trips, key, at)
        require(route in routes and service in masks, f"{at} hat veya takvim tanımsız.")
        require(row.get("direction_id", "") in ("", "0", "1"), f"{at} yön geçersiz.")
        require(shape in ordered_shapes or (not shape and routes[route] != 3), f"{at} geometri tanımsız.")
        trips[key] = (route, service, shape, at, row.get("direction_id", ""))
        used["routes"].add(route)
        used["shapes"].add(shape)
        used["services"].add(service)

    schedules = defaultdict(dict)
    missing_times = 0
    for row, at in read("stop_times", "trip_id stop_id stop_sequence arrival_time departure_time"):
        trip, stop = row["trip_id"], row["stop_id"]
        require(trip in trips and stop in stops and stop not in station_ids,
                f"{at} sefer veya biniş durağı tanımsız.")
        at = f"{at} ({trips[trip][3]})"
        order = number(row["stop_sequence"], at)
        require(order not in schedules[trip], f"{at} mükerrer durak sırası.")
        arr, dep = row["arrival_time"], row["departure_time"]
        flag = row.get("timepoint", "")
        require(flag in ("", "0", "1"), f"{at} timepoint geçersiz.")
        if not arr and not dep and flag == "0":
            arrive = depart = None
            missing_times += 1
        else:
            arrive, depart = clock(arr, at), clock(dep, at)
            require(arrive <= depart, f"{at} varış kalkıştan sonra.")
        schedules[trip][order] = (stop, arrive, depart)
        used["stops"].add(stop)

    # A shape and ordered stops can be shared by several route identifiers.
    runs = defaultdict(list)
    for key, (route, service, shape, at, direction) in trips.items():
        rows_by_order = schedules.pop(key, {})
        calls = [rows_by_order[i] for i in sorted(rows_by_order)]
        require(len({s for s, _, _ in calls}) >= 2, f"{at} bir seferde iki farklı durak bulunmalı.")
        require(calls[0][2] is not None and calls[-1][1] is not None, f"{at} başlangıç veya bitiş saati eksik.")
        previous = -1
        for _, arrive, depart in calls:
            if arrive is not None:
                require(previous <= arrive, f"{at} seferin durak saatleri geriye gidiyor.")
                previous = depart
        if routes[route] != 3:
            continue
        pattern = (shape, tuple(stop for stop, _, _ in calls))
        if pattern not in runs:
            try:
                error = check_route([stops[stop] for stop in pattern[1]], ordered_shapes[shape])
            except (OSError, ValueError, TypeError, LookupError, AttributeError,
                    OverflowError, ShapelyError) as cause:
                raise Invalid("Yerel Mersin sınır dosyası okunamadı veya geçersiz.") from cause
            if error is not None:
                raise Invalid(f"{at} {error}")
        runs[pattern].append((refs[route], direction, service, calls[0][2]))

    counts["bus_patterns"] = len(runs)
    counts["bus_route_patterns"] = sum(len({r[0] for r in group}) for group in runs.values())
    for table, keys in (("stops", stops), ("routes", routes), ("shapes", ordered_shapes), ("services", masks)):
        unused = len(set(keys) - used[table])
        if unused:
            warnings.append(f"{table} içinde {unused} kullanılmayan kayıt var.")
    if missing_times:
        warnings.append(f"{missing_times} ara durak saati belirtilmemiş. Tahmin yapılmadı.")
    for index, item in enumerate(report["days"]):
        summarize(item, 1 << index, masks, runs)


def check_feed_days(path, days):
    """Return shared validation results and daily service summaries in input order."""
    days = tuple(islice(days, MAX_DAYS + 1))
    if not 1 <= len(days) <= MAX_DAYS or not all(type(day) is date for day in days):
        raise ValueError(f"1 ile {MAX_DAYS} arasında hizmet günü gerekli.")
    if len(set(days)) != len(days):
        raise ValueError("Aynı hizmet günü tekrar edilemez.")
    report = {"ok": False, "sha256": None, "counts": {}, "issues": [], "warnings": [],
              "days": [{"date": day.isoformat(), "weekday": day.isoweekday(),
                        "active": {}, "directions": []} for day in days]}
    try:
        with Path(path).open("rb") as stream:
            require(stream.seek(0, 2) <= MAX_ARCHIVE, "GTFS ZIP boyut sınırını aşıyor.")
            stream.seek(0)
            report["sha256"] = hashlib.file_digest(stream, "sha256").hexdigest()
            with zipfile.ZipFile(stream) as archive:
                inspect_feed(archive, days, report)
    except Invalid as error:
        report["issues"].append(str(error))
    except (OSError, EOFError, csv.Error, UnicodeError, zipfile.BadZipFile,
            zlib.error, NotImplementedError):
        report["issues"].append("ZIP veya UTF-8 CSV dosyası okunamadı.")
    if report["issues"]:
        for item in report["days"]:
            item.update(status="invalid_feed", active={}, directions=[])
            item.pop("exceptions", None)
    else:
        report["ok"] = all(item["status"] == "active" for item in report["days"])
    return report


def check_feed(path, day):
    """Preserve the original flat report and failure semantics for one day."""
    report = check_feed_days(path, [day])
    report.update(report.pop("days")[0])
    if report["status"] == "no_service":
        report["issues"].append("Seçilen hizmet gününde etkin otobüs seferi yok.")
    elif report["status"] == "outside_period":
        report["issues"].append("Seçilen tarih raporda esas alınan dönemin dışında.")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("feed", type=Path)
    parser.add_argument("--date", type=date.fromisoformat, action="append", required=True)
    args = parser.parse_args()
    try:
        result = (check_feed(args.feed, args.date[0]) if len(args.date) == 1
                  else check_feed_days(args.feed, args.date))
    except ValueError as error:
        parser.error(str(error))
    print(json.dumps(result, ensure_ascii=False, sort_keys=True, indent=2))
    raise SystemExit(0 if result["ok"] else 1)

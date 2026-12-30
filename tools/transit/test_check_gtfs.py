"""Synthetic GTFS records only. Nothing is exported to application assets."""
import json
import subprocess
import sys
import tempfile
import unittest
import warnings
import zipfile
from datetime import date, timedelta
from pathlib import Path
from unittest.mock import patch

import mersin
from check_gtfs import check_feed, check_feed_days


DAY = date(2026, 7, 6)  # Monday


class CheckFeedTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.path = Path(work.name) / "input.zip"
        self.tables = {
            "agency": ("agency_id,agency_name,agency_url,agency_timezone\n"
                       "a,Örnek,https://test.invalid,Europe/Istanbul"),
            "routes": ("route_id,agency_id,route_short_name,route_long_name,route_type\n"
                       "r,a,7,\"A, B\",3"),
            "trips": ("trip_id,route_id,service_id,shape_id,direction_id\n"
                      "t,r,s,x,0\nu,r,s,y,1"),
            "stops": ("stop_id,stop_name,stop_lat,stop_lon\n"
                      "i,İlk,36.80,34.62\nj,Ara,36.81,34.63\nk,Son,36.82,34.64"),
            "shapes": ("shape_id,shape_pt_lat,shape_pt_lon,shape_pt_sequence\n"
                       "x,36.82,34.64,2\nx,36.80,34.62,0\n"
                       "y,36.80,34.62,4\ny,36.82,34.64,0"),
            "stop_times": (
                "trip_id,stop_id,stop_sequence,arrival_time,departure_time,timepoint\n"
                "t,k,7,08:42:00,08:42:00,1\nu,k,0,24:15:00,24:15:00,1\n"
                "t,i,0,7:01:00,07:02:00,1\nu,i,2,25:00:00,25:00:00,1\nt,j,4,,,0"
            ),
            "calendar": (
                "service_id,monday,tuesday,wednesday,thursday,friday,saturday,sunday,"
                "start_date,end_date\ns,1,1,1,1,1,0,0,20260701,20260731"
            ),
            "calendar_dates": "service_id,date,exception_type\ns,20260705,1\ns,20260707,2",
        }

    def write(self):
        with zipfile.ZipFile(self.path, "w", zipfile.ZIP_DEFLATED) as z:
            for name, text in self.tables.items():
                z.writestr(name + ".txt", text.encode("utf-8-sig"))

    def result(self, day=DAY):
        self.write()
        return check_feed(self.path, day)

    def test_unordered_rows_interleaved_trips_and_midnight(self):
        report = self.result()
        self.assertTrue(report["ok"], report)
        self.assertEqual(5, report["counts"]["stop_times"])
        self.assertEqual(4, report["counts"]["shapes"])
        self.assertEqual(3, report["active"]["stops"])
        self.assertEqual(2, report["active"]["shapes"])
        self.assertEqual(2, report["active"]["trips"])
        self.assertEqual("07:02:00", report["active"]["first_departure"])
        self.assertEqual("24:15:00", report["active"]["last_departure"])
        self.assertEqual("2026-07-06", report["date"])
        self.assertEqual(report, check_feed(self.path, DAY))
        self.assertEqual(64, len(report["sha256"]))
        self.assertTrue(report["warnings"])

    def test_addition_removal_expiry_and_dates_only(self):
        self.assertTrue(self.result(date(2026, 7, 5))["ok"])
        self.assertFalse(self.result(date(2026, 7, 7))["ok"])
        self.assertFalse(self.result(date(2026, 8, 3))["ok"])
        del self.tables["calendar"]
        self.assertTrue(self.result(date(2026, 7, 5))["ok"])
        self.assertFalse(self.result()["ok"])

    def test_duplicate_keys_and_missing_files(self):
        for name, text in list(self.tables.items()):
            with self.subTest(name=name):
                self.tables[name] += "\n" + text.splitlines()[-1]
                self.assertFalse(self.result()["ok"])
                self.tables[name] = text
        for name in ("agency", "shapes", "routes", "stops", "stop_times", "trips"):
            original = self.tables.pop(name)
            self.assertFalse(self.result()["ok"])
            self.tables[name] = original

    def test_malformed_references_values_order_and_csv(self):
        cases = [
            ("routes", "r,a,", "r,z,"), ("trips", "t,r,s,x", "t,?,s,x"),
            ("trips", "t,r,s,x", "t,r,?,x"), ("trips", "t,r,s,x", "t,r,s,"),
            ("trips", "t,r,s,x", "t,r,s,?"), ("stop_times", "t,i,0", "z,i,0"),
            ("stop_times", "u,k,0", "u,z,0"), ("stops", "36.80", "nan"),
            ("shapes", "34.64", "181"), ("shapes", "36.82,34.64", "36.80,34.62"),
            ("shapes", "x,36.80", "y,36.80"), ("calendar", "20260701", "20260801"),
            ("calendar", "s,1,1", "s,2,1"), ("calendar_dates", "20260705", "20260229"),
            ("calendar_dates", "20260707,2", "20260707,3"),
            ("stop_times", "07:02:00", "07:65:00"), ("stop_times", "07:02:00", "07:00:00"),
            ("stop_times", "08:42:00", "06:20:00"), ("stop_times", "t,j,4", "t,j,-1"),
            ("stop_times", "t,j,4", "t,j,7"), ("stop_times", "t,j,4", "t,j,9"),
            ("stop_times", "t,j,4,,,0", "t,j,4,,,1"), ("stop_times", "u,i,2", "u,k,2"),
            ("routes", "route_long_name", "route_id"), ("stops", "İlk,", "A,B,"),
            ("agency", "Europe/Istanbul", "Europe/Paris"),
        ]
        for table, old, new in cases:
            with self.subTest(table=table, change=(old, new)):
                original = self.tables[table]
                self.assertIn(old, original)
                self.tables[table] = original.replace(old, new)
                report = self.result()
                self.assertFalse(report["ok"], report)
                self.assertTrue(report["issues"])
                self.tables[table] = original

    def test_unsupported_frequency_based_feed_and_expired_feed_info(self):
        self.tables["frequencies"] = "trip_id,start_time,end_time,headway_secs\nt,06:00:00,23:00:00,900"
        self.assertFalse(self.result()["ok"])
        self.tables.pop("frequencies")
        self.tables["feed_info"] = "feed_start_date,feed_end_date\n20260601,20260630"
        self.assertFalse(self.result()["ok"])

    def test_broken_or_ambiguous_archive(self):
        self.path.write_bytes(b"bad")
        self.assertFalse(check_feed(self.path, DAY)["ok"])
        self.write()
        with patch("check_gtfs.MAX_UNPACKED", 100):
            self.assertFalse(check_feed(self.path, DAY)["ok"])
        for member in ("routes.txt", "../routes.txt", "path/ROUTES.TXT"):
            with self.subTest(member=member):
                self.write()
                with warnings.catch_warnings(), zipfile.ZipFile(self.path, "a") as z:
                    warnings.simplefilter("ignore", UserWarning)
                    z.writestr(member, "x")
                self.assertFalse(check_feed(self.path, DAY)["ok"])

    def test_ordered_coordinates_and_identical_run_reuse(self):
        self.tables["trips"] += "\nv,r,s,x,0"
        self.tables["stop_times"] += ("\nv,i,1,09:00:00,09:00:00,1"
                                      "\nv,j,2,09:15:00,09:15:00,1"
                                      "\nv,k,5,09:30:00,09:30:00,1")
        with patch("check_gtfs.check_route", return_value=None) as check:
            result = self.result()
            self.assertTrue(result["ok"], result)
            self.assertEqual(check.call_count, 2)
            check.assert_any_call([(36.80, 34.62), (36.81, 34.63), (36.82, 34.64)],
                                  [(36.80, 34.62), (36.82, 34.64)])
        self.tables["trips"] = self.tables["trips"].replace("u,r,s,y", "u,r,s,x")
        self.assertFalse(self.result()["ok"])

    def test_two_routes_sharing_one_geometric_pattern(self):
        self.tables["routes"] += "\nother,a,12,,3"
        self.tables["trips"] += "\nv,other,s,x,0"
        self.tables["stop_times"] += ("\nv,i,1,09:00:00,09:00:00,1"
                                      "\nv,j,2,09:15:00,09:15:00,1"
                                      "\nv,k,5,09:30:00,09:30:00,1")
        with patch("check_gtfs.check_route", wraps=mersin.check_route) as check:
            report = self.result()
        self.assertTrue(report["ok"], report)
        self.assertEqual(2, check.call_count)
        self.assertEqual(2, report["counts"]["bus_patterns"])
        self.assertEqual(3, report["counts"]["bus_route_patterns"])
        self.assertEqual(2, report["active"]["routes"])

    def test_trip_errors_identify_source_row_without_exposing_identifiers(self):
        for table, old, new, line in (
            ("trips", "u,r,s,y", "u,r,s,x", 3),
            ("stop_times", "08:42:00", "06:20:00", 2),
            ("stop_times", "u,i,2", "u,k,2", 3),
            ("stop_times", "u,i,2,25:00:00,25:00:00,1", "u,i,2,,,0", 3),
            ("stop_times", "07:02:00", "", 2),
        ):
            with self.subTest(table=table, old=old):
                original = self.tables.copy()
                self.tables[table] = self.tables[table].replace(old, new)
                for name in ("trips", "stop_times"):
                    self.tables[name] = self.tables[name].replace("\nu,", "\nprivate-id,")
                report = self.result()
                self.assertFalse(report["ok"])
                self.assertIn(f"trips.txt:{line}", report["issues"][0])
                self.assertNotIn("private-id", json.dumps(report))
                self.tables = original

    def test_bad_local_boundary_is_distinct_from_invalid_zip(self):
        path = self.path.with_name("boundary.geojson")
        self.addCleanup(mersin._city.cache_clear)
        for data in (None, "{", "{}", '{"features":[null]}'):
            with self.subTest(data=data), patch("mersin.BOUNDARY", path):
                if data is not None:
                    path.write_text(data)
                mersin._city.cache_clear()
                report = self.result()
                self.assertFalse(report["ok"])
                self.assertIn("Mersin sınır", report["issues"][0])
                self.assertNotIn("ZIP", report["issues"][0])

    def test_an_unused_route_is_reported_not_silently_dropped(self):
        self.tables["routes"] += "\nunused,a,10,,3"
        result = self.result()
        self.assertEqual(2, result["counts"]["bus_routes"])
        self.assertEqual(1, result["active"]["routes"])
        self.assertTrue(any("routes" in text for text in result["warnings"]))

    def test_multiple_dates_parse_and_check_geometries_once(self):
        days = [DAY, date(2026, 7, 4), date(2026, 7, 5), date(2026, 7, 7),
                date(2026, 6, 30), date(2026, 8, 1)]
        self.write()
        opened = []
        original = zipfile.ZipFile.open

        def watch(archive, member, *args, **kwargs):
            opened.append(member.filename)
            return original(archive, member, *args, **kwargs)

        with patch.object(zipfile.ZipFile, "open", watch), \
                patch("check_gtfs.check_route", wraps=mersin.check_route) as check:
            report = check_feed_days(self.path, days)
        self.assertCountEqual(opened, [name + ".txt" for name in self.tables])
        self.assertEqual(check.call_count, 2)
        self.assertFalse(report["ok"])
        items = report["days"]
        self.assertEqual([entry["date"] for entry in items], [d.isoformat() for d in days])
        self.assertEqual([entry["weekday"] for entry in items], [1, 6, 7, 2, 2, 6])
        self.assertEqual([entry["status"] for entry in items], [
            "active", "no_service", "active", "no_service", "outside_period", "outside_period"])
        self.assertEqual(items[2]["exceptions"], {"added": 1, "removed": 0})
        self.assertEqual(items[3]["exceptions"], {"added": 0, "removed": 1})
        self.assertEqual(items[0]["active"], items[2]["active"])
        self.assertEqual(items[3]["directions"], [])
        for d, multi in zip(days, items):
            single = check_feed(self.path, d)
            self.assertEqual(single["active"], multi["active"])
            self.assertEqual(single["status"], multi["status"])
            self.assertEqual(single["directions"], multi["directions"])

    def test_route_and_direction_summaries_preserve_unknown_and_late_departures(self):
        self.tables["routes"] += "\nprivate-id,a,10,,3"
        self.tables["trips"] += "\nv,r,s,x,0\nw,r,s,x,\nz,private-id,s,x,0"
        self.tables["stop_times"] += (
            "\nv,i,0,27:04:00,27:05:00,1\nv,k,1,28:05:00,28:05:00,1"
            "\nw,i,0,08:05:00,08:05:00,1\nw,k,1,09:05:00,09:05:00,1"
            "\nz,i,0,08:02:00,08:02:00,1\nz,k,1,10:05:00,10:05:00,1")
        self.write()
        report = check_feed_days(self.path, [DAY, date(2026, 7, 5)])
        self.assertTrue(report["ok"], report)
        item = report["days"][0]
        self.assertEqual(item["active"]["trips"], 5)
        self.assertEqual(item["active"]["stops"], 3)
        self.assertEqual(item["active"]["last_departure"], "27:05:00")
        groups = {(g["route_ref"], g["direction_id"]): g for g in item["directions"]}
        self.assertEqual(len(groups), 4)
        self.assertEqual(groups["routes.txt:2", 0], {
            "route_ref": "routes.txt:2", "direction_id": 0, "trips": 2,
            "stops": 3, "first_departure": "07:02:00", "last_departure": "27:05:00"})
        self.assertEqual(groups["routes.txt:2", 1]["first_departure"], "24:15:00")
        self.assertEqual(groups["routes.txt:2", None]["trips"], 1)
        self.assertEqual(groups["routes.txt:3", 0]["stops"], 2)
        for value in ("private-id", "Örnek", "34.62", "İlk", "A, B"):
            self.assertNotIn(value, json.dumps(report, ensure_ascii=False))

    def test_calendar_only_exceptions_with_switching_service_and_no_direction_field(self):
        del self.tables["calendar"]
        self.tables["calendar_dates"] = "service_id,date,exception_type\ns,20260706,1\nq,20260707,1"
        self.tables["trips"] = "trip_id,route_id,service_id,shape_id\nt,r,s,x\nu,r,q,y"
        self.write()
        result = check_feed_days(self.path, [DAY, DAY + timedelta(days=1)])
        self.assertTrue(result["ok"], result)
        self.assertEqual([d["active"]["last_departure"] for d in result["days"]],
                         ["07:02:00", "24:15:00"])
        self.assertIsNone(result["days"][0]["directions"][0]["direction_id"])

    def test_invalid_feed_is_not_an_empty_day_or_publication_period_error(self):
        self.tables["feed_info"] = "feed_start_date,feed_end_date\n20260706,20260708"
        days = [DAY, date(2026, 7, 5), date(2026, 7, 7), date(2026, 7, 9)]
        self.write()
        report = check_feed_days(self.path, days)
        self.assertEqual([d["status"] for d in report["days"]],
                         ["active", "outside_period", "no_service", "outside_period"])
        self.tables["stop_times"] = self.tables["stop_times"].replace("07:02:00", "07:60:00")
        self.write()
        report = check_feed_days(self.path, days)
        self.assertFalse(report["ok"])
        self.assertTrue(report["issues"])
        self.assertTrue(all(d["status"] == "invalid_feed" and not d["directions"]
                            for d in report["days"]))

    def test_feed_info_overrides_each_calendar_boundary_independently(self):
        days = [date(2026, 6, 30), date(2026, 7, 1), DAY,
                date(2026, 7, 31), date(2026, 8, 1)]
        outside, empty, active = "outside_period", "no_service", "active"
        raw = {"start": "2026-07-01", "end": "2026-07-31"}
        cases = [
            ("20260630", "20260801", [empty, active, active, active, empty]),
            ("20260706", "20260706", [outside, outside, active, outside, outside]),
            ("20260630", "", [empty, active, active, active, outside]),
            ("", "20260801", [outside, active, active, active, empty]),
            ("20260706", "", [outside, outside, active, active, outside]),
            ("", "20260706", [outside, active, active, outside, outside]),
            ("", "", [outside, active, active, active, outside]),
        ]
        for start, end, expected in cases:
            with self.subTest(start=start, end=end):
                self.tables["feed_info"] = f"feed_start_date,feed_end_date\n{start},{end}"
                self.write()
                report = check_feed_days(self.path, days)
                self.assertEqual(raw, report["calendar_range"])
                self.assertEqual(report["effective_range"], {
                    "start": date.fromisoformat(start).isoformat() if start else raw["start"],
                    "end": date.fromisoformat(end).isoformat() if end else raw["end"],
                })
                self.assertEqual([d["status"] for d in report["days"]], expected)

    def test_single_date_before_an_unstarted_publication_has_no_expiry_claim(self):
        self.tables["feed_info"] = "feed_start_date,feed_end_date\n20260901,20260930"
        report = self.result(date(2026, 8, 15))
        self.assertEqual(report["status"], "outside_period")
        self.assertNotIn("sona erdi", report["issues"][0])
        self.assertEqual(self.result(date(2026, 9, 1))["status"], "no_service")
        self.tables["feed_info"] = "feed_start_date,feed_end_date\n20260901,20260801"
        self.assertEqual(self.result()["status"], "invalid_feed")

    def test_date_limits_and_duplicate_dates_fail_before_opening_the_file(self):
        for days in ([], [DAY, DAY], [DAY + timedelta(days=n) for n in range(15)]):
            with self.subTest(days=days), self.assertRaises(ValueError):
                check_feed_days(self.path, days)

    def test_two_week_limit_and_conflicting_exceptions(self):
        days = [DAY + timedelta(days=n) for n in range(14)]
        self.write()
        self.assertEqual(len(check_feed_days(self.path, days)["days"]), 14)
        self.tables["calendar_dates"] += "\ns,20260707,1"
        self.write()
        result = check_feed_days(self.path, days)
        self.assertTrue(all(item["status"] == "invalid_feed" for item in result["days"]))
        self.assertIn("calendar_dates.txt:4", result["issues"][0])

    def test_cli_multiple_dates(self):
        self.write()
        cli = [sys.executable, str(Path(__file__).with_name("check_gtfs.py")),
               str(self.path), "--date", "2026-07-06", "--date"]
        for other, code in (("2026-07-05", 0), ("2026-07-04", 1), ("2026-07-06", 2)):
            result = subprocess.run(cli + [other], capture_output=True, check=False)
            self.assertEqual(result.returncode, code)
            if code < 2:
                self.assertEqual(len(json.loads(result.stdout)["days"]), 2)

    def test_cli_json_and_exit_code(self):
        self.write()
        for day, code in (("2026-07-06", 0), ("2026-07-07", 1)):
            result = subprocess.run(
                [sys.executable, str(Path(__file__).with_name("check_gtfs.py")),
                 str(self.path), "--date", day], capture_output=True, check=False)
            self.assertEqual(code, result.returncode)
            self.assertEqual(not code, json.loads(result.stdout)["ok"])

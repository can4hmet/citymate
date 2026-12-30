"""Synthetic routes checked against the same Mersin boundary as CityMate."""
import unittest

from mersin import check_route


A = (36.80, 34.62)
B = (36.81, 34.63)
C = (36.82, 34.64)


class MersinRouteTest(unittest.TestCase):
    def test_segment_interiors_and_repeated_vertices(self):
        self.assertIsNone(check_route([A, B, C], [A, A, C]))

    def test_loop_uses_return_leg_instead_of_first_occurrence(self):
        self.assertIsNone(check_route([A, B, C, B, A], [A, C, A]))
        self.assertIsNotNone(check_route([A, C, B], [A, C]))
        self.assertIsNotNone(check_route([C, B, A], [A, C]))

    def test_offset_from_straight_section(self):
        end = (36.8, 34.64)
        for lat, expected in [(36.8008, True), (36.8010, False)]:
            with self.subTest(latitude=lat):
                issue = check_route([A, (lat, 34.63), end], [A, end])
                self.assertEqual(issue is None, expected)

    def test_close_stops_on_one_segment_need_consistent_positions(self):
        end = (36.8, 34.64)
        # Both stops are reachable within tolerance at the same point.
        stops = [A, (36.8, 34.631), (36.8, 34.629), end]
        self.assertIsNone(check_route(stops, [A, end]))
        stops[1] = (36.8, 34.632)
        self.assertIsNotNone(check_route(stops, [A, end]))

    def test_coastline_and_wrong_city(self):
        # Both ends inside the province, but the chord crosses the sea.
        far = (36.39, 33.95)
        self.assertIsNotNone(check_route([A, far], [A, far]))
        elsewhere = [(39.93, 32.85), (39.94, 32.86)]
        self.assertIsNotNone(check_route(elsewhere, elsewhere))
        self.assertIsNotNone(check_route([A[::-1], C[::-1]], [A[::-1], C[::-1]]))

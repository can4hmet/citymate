import json
import unittest

from shapely.geometry import shape

import build_boundaries as boundaries


class DetailedBoundariesTest(unittest.TestCase):
    def test_every_source_component_survives_with_same_extent_and_area(self):
        source = json.loads(boundaries.GEOMETRY_SOURCE.read_text(encoding='utf-8'))
        metadata = boundaries.load_metadata()
        cities = boundaries.build_cities(source, metadata)
        self.assertEqual(set(cities), {r['slug'] for r in metadata.values()})
        self.assertEqual(len(cities), 81)
        for original in source['features']:
            slug = metadata[original['properties']['id']]['slug']
            feature = cities[slug]['features'][0]
            before = shape(original['geometry'])
            after = shape(feature['geometry'])
            with self.subTest(slug=slug):
                self.assertEqual(feature['properties']['slug'], slug)
                self.assertTrue(after.is_valid)
                self.assertEqual(after.geom_type, before.geom_type)
                self.assertEqual(len(getattr(after, 'geoms', [after])),
                                 len(getattr(before, 'geoms', [before])))
                self.assertLess(abs(after.area / before.area - 1), 0.0001)
                for actual, expected in zip(after.bounds, before.bounds):
                    self.assertAlmostEqual(actual, expected, delta=0.00001)


if __name__ == '__main__':
    unittest.main()

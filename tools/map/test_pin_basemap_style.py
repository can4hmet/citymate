"""Tests for tools/map/pin_basemap_style.py's zoom-tuning step (B2) and a
smoke check that the pre-existing ROLES / FORBIDDEN_SOURCE_LAYERS
enforcement wasn't weakened along the way.

Run:  cd tools/map && python -m unittest test_pin_basemap_style
"""

import copy
import unittest

import pin_basemap_style as style


def _base_layers():
    """Minimal stand-ins for the layers `tune_zoom_layers` touches, shaped
    like the real donor layers (see the committed openfreemap_base.json)
    but trimmed to only the keys the function reads or writes.
    """
    return [
        {"id": "place_suburb", "maxzoom": 15, "layout": {"text-field": "x"}},
        {"id": "place_other", "maxzoom": 14, "layout": {"text-field": "x"}},
        {"id": "place_town", "maxzoom": 15, "layout": {"text-field": "x"}},
        {"id": "place_city", "maxzoom": 14, "layout": {"text-field": "x"}},
        {"id": "place_city_large", "maxzoom": 12, "layout": {"text-field": "x"}},
        {"id": "building", "minzoom": 12, "paint": {"fill-antialias": True}},
        {
            "id": "highway_major_subtle",
            "minzoom": 6,
            "maxzoom": 11,
            "paint": {"line-width": 2},
        },
        {
            "id": "highway_major_casing",
            "minzoom": 11,
            "paint": {"line-dasharray": [12, 0]},
        },
        {"id": "highway_major_inner", "minzoom": 11, "paint": {}},
    ]


class TuneZoomLayersTest(unittest.TestCase):
    def setUp(self):
        self.tuned = {
            layer["id"]: layer
            for layer in style.tune_zoom_layers(copy.deepcopy(_base_layers()))
        }

    def test_widens_suburb_and_other_maxzoom_to_18(self):
        self.assertEqual(self.tuned["place_suburb"]["maxzoom"], 18)
        self.assertEqual(self.tuned["place_other"]["maxzoom"], 18)

    def test_leaves_town_city_and_city_large_maxzoom_untouched(self):
        self.assertEqual(self.tuned["place_town"]["maxzoom"], 15)
        self.assertEqual(self.tuned["place_city"]["maxzoom"], 14)
        self.assertEqual(self.tuned["place_city_large"]["maxzoom"], 12)

    def test_building_keeps_its_minzoom_and_gains_an_opacity_ramp(self):
        building = self.tuned["building"]
        self.assertEqual(building["minzoom"], 12)
        self.assertEqual(
            building["paint"]["fill-opacity"],
            ["interpolate", ["linear"], ["zoom"], 12, 0.0, 13, 0.35, 14, 1.0],
        )
        # the donor's own paint property survives the merge
        self.assertIs(building["paint"]["fill-antialias"], True)

    def test_major_road_handover_cross_fades_over_z10_5_to_11_5(self):
        subtle = self.tuned["highway_major_subtle"]
        casing = self.tuned["highway_major_casing"]
        inner = self.tuned["highway_major_inner"]

        self.assertEqual(subtle["maxzoom"], 11.5)
        self.assertEqual(casing["minzoom"], 10.5)
        self.assertEqual(inner["minzoom"], 10.5)

        fade_out = ["interpolate", ["linear"], ["zoom"], 10.5, 1.0, 11.5, 0.0]
        fade_in = ["interpolate", ["linear"], ["zoom"], 10.5, 0.0, 11.5, 1.0]
        self.assertEqual(subtle["paint"]["line-opacity"], fade_out)
        self.assertEqual(casing["paint"]["line-opacity"], fade_in)
        self.assertEqual(inner["paint"]["line-opacity"], fade_in)

        # subtle's own low-zoom entry point (z6) is untouched by this fix
        self.assertEqual(subtle["minzoom"], 6)
        # a pre-existing paint property on casing survives the merge
        self.assertEqual(casing["paint"]["line-dasharray"], [12, 0])

    def test_five_label_layers_get_generous_collision_padding(self):
        for layer_id in (
            "place_suburb",
            "place_other",
            "place_town",
            "place_city",
            "place_city_large",
        ):
            with self.subTest(layer_id=layer_id):
                layer = self.tuned[layer_id]
                # a layout property, not a paint one -- it feeds the
                # collision engine, not how an already-placed label draws
                self.assertEqual(layer["layout"]["text-padding"], 4)
                self.assertNotIn("text-padding", layer.get("paint", {}))

    def test_fails_loudly_when_a_tuned_layer_is_missing(self):
        # Same contract as ROLES: donor drift should stop the build, not
        # silently skip a tuning step.
        layers = [l for l in _base_layers() if l["id"] != "place_suburb"]
        with self.assertRaises(SystemExit):
            style.tune_zoom_layers(layers)

    def test_does_not_reorder_the_layer_list(self):
        ids = [layer["id"] for layer in _base_layers()]
        tuned_ids = [
            layer["id"]
            for layer in style.tune_zoom_layers(copy.deepcopy(_base_layers()))
        ]
        self.assertEqual(tuned_ids, ids)


class ExistingSafetyChecksStillWorkTest(unittest.TestCase):
    """Smoke tests that decisions 2-5 did not weaken the pre-existing
    ROLES / FORBIDDEN_SOURCE_LAYERS enforcement.
    """

    def test_strip_colours_rejects_a_layer_with_no_assigned_role(self):
        with self.assertRaises(SystemExit):
            style.strip_colours({"id": "brand_new_layer", "paint": {}})

    def test_strip_colours_rejects_a_role_mismatch(self):
        # 'water' is only ever assigned fill-color -- a second colour
        # property here would mean the donor style changed under the table.
        with self.assertRaises(SystemExit):
            style.strip_colours(
                {
                    "id": "water",
                    "paint": {"fill-color": "#000", "fill-outline-color": "#000"},
                }
            )

    def test_find_smuggled_layers_flags_poi_source_layers(self):
        kept = [
            {"id": "water", "source-layer": "water"},
            {"id": "poi_label", "source-layer": "poi_label"},
        ]
        self.assertEqual(style.find_smuggled_layers(kept), {"poi_label"})

    def test_find_smuggled_layers_is_empty_for_a_clean_style(self):
        kept = [{"id": "water", "source-layer": "water"}]
        self.assertEqual(style.find_smuggled_layers(kept), set())


if __name__ == "__main__":
    unittest.main()

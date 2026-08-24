import 'dart:convert';

import 'package:citymate/features/map/data/map_style.dart';
import 'package:flutter/painting.dart';

/// The id the province geometry is registered under, so the screen and the
/// style cannot disagree about what to query when someone taps.
const String provinceSourceId = 'provinces';

/// The layer a tap is tested against — the filled body of a province, not
/// its outline. Naming these rather than repeating string literals is what
/// keeps a renamed layer from silently turning taps off.
const String provinceFillLayerId = 'province-fill';

/// The always-present highlight layer, filtered to whichever province is
/// selected. See [selectionFilter].
const String provinceSelectedLayerId = 'province-selected';

/// The filter that picks out one province, or none.
///
/// `''` is a slug no province has, so an empty selection is a layer that
/// matches nothing rather than a layer that is not there. Adding and
/// removing a layer per tap would mean re-encoding the style document,
/// which carries 310 KB of geometry.
List<dynamic> selectionFilter(String? slug) => [
  '==',
  ['get', 'slug'],
  slug ?? '',
];

/// The style behind the city picker: 81 shapes on the app's own ground.
///
/// **There is no map here, and that is the point.** CLAUDE.md §2 says the
/// area outside a chosen city is not dimmed but absent, and at the country
/// scale *every* area is outside a chosen city — so the picker draws
/// provinces on the surface the app would have painted anyway, and nothing
/// else. No streets, because a street at this scale is a smear. No tiles,
/// no glyph server, no sprite sheet: the whole screen is one bundled
/// GeoJSON, which is why it works with the radio off. The offline case is
/// not handled here so much as made impossible to fail.
///
/// **No labels either.** Province names come from the list and from the
/// card that opens on a tap, not from a symbol layer. Two reasons, and
/// either would be enough: MapLibre fetches type from a glyph server, so
/// map-drawn names would be the one part of this screen that breaks in
/// aeroplane mode; and 81 names at a zoom where the whole country fits
/// collide into a mess that hides more than it shows.
///
/// Selection is a *filter* on a layer that is always present, never a layer
/// added or removed. Rebuilding this document costs a 310 KB parse, which
/// is not a thing to do in the frame where someone has just tapped.
String buildProvinceCanvasStyle({
  required MapPalette palette,
  required String provincesGeoJson,
  required Color voidColour,
  String? selectedSlug,
}) {
  final openGround = palette.land;
  // A closed province is neither the ground nor a city: it has to read as a
  // place that exists and cannot be entered yet. Nearer the void than the
  // land, so the one open province is unmistakably the brighter thing on
  // screen even before anyone reads a label.
  final closedGround = Color.lerp(voidColour, openGround, 0.38)!;

  final openEdge = palette.roadMinor;
  final closedEdge = Color.lerp(closedGround, openEdge, 0.45)!;

  final style = <String, dynamic>{
    'version': 8,
    'name': 'CityMate — il seçimi',
    'sources': {
      provinceSourceId: {
        'type': 'geojson',
        // Inline rather than by URL. There is no URL that would work: the
        // file is in the bundle, and a style cannot read an asset path.
        'data': jsonDecode(provincesGeoJson),
      },
    },
    'layers': [
      {
        'id': 'canvas-background',
        'type': 'background',
        'paint': {'background-color': mapCssColour(voidColour)},
      },
      {
        'id': provinceFillLayerId,
        'type': 'fill',
        'source': provinceSourceId,
        'paint': {
          'fill-color': [
            'case',
            ['get', 'open'],
            mapCssColour(openGround),
            mapCssColour(closedGround),
          ],
        },
      },
      {
        'id': 'province-line',
        'type': 'line',
        'source': provinceSourceId,
        'layout': {'line-join': 'round', 'line-cap': 'round'},
        'paint': {
          'line-color': [
            'case',
            ['get', 'open'],
            mapCssColour(openEdge),
            mapCssColour(closedEdge),
          ],
          // An open province is drawn with a heavier edge than a closed
          // one. Weight is the cue that survives being colour-blind, being
          // outdoors, and being a 2 mm shape on a phone.
          'line-width': [
            'case',
            ['get', 'open'],
            1.6,
            0.8,
          ],
        },
      },
      {
        'id': provinceSelectedLayerId,
        'type': 'line',
        'source': provinceSourceId,
        'layout': {'line-join': 'round', 'line-cap': 'round'},
        'filter': selectionFilter(selectedSlug),
        'paint': {
          'line-color': mapCssColour(palette.roadBody),
          'line-width': 3.0,
        },
      },
    ],
  };

  return jsonEncode(style);
}

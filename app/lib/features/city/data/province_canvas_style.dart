import 'dart:convert';

import 'package:citymate/features/map/data/map_style.dart';
import 'package:flutter/foundation.dart';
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
/// The colours the picker is drawn in.
///
/// Deliberately *not* [MapPalette]. That palette describes a city map —
/// ground, water, road surface — and the picker is not one: it has no
/// streets and no water, and its ground is the app's own. Reusing it was
/// the first attempt and it produced the screenshot that started this
/// rewrite: an open province at the map's land colour (#0D1015) sitting on
/// the app's void (#030711), two shades of near-black one step apart, on a
/// screen whose entire content is the difference between them.
///
/// Figure and ground, then. The provinces step *away* from the void, in
/// whichever direction the theme has room to move — up out of a near-black
/// ground, down out of a near-white one — and the one open province carries
/// the brand on top of that, because it is the only thing on this screen
/// that can actually be entered.
@immutable
class ProvinceCanvasColours {
  const ProvinceCanvasColours({
    required this.ground,
    required this.ink,
    required this.brand,
  });

  /// Outside every province. The app's own nothing (§2).
  final Color ground;

  /// The theme's text colour, which is the direction the provinces move in.
  final Color ink;

  /// The brand, for the province that is open.
  final Color brand;

  /// How far a province lifts off the ground, in HSL lightness.
  ///
  /// Large, and measured rather than guessed. This is a whole-country
  /// silhouette, not a chip on a card, and lightness is not luminance: on a
  /// ground as dark as #030711 a step of 0.16 still only buys 1.35:1, which
  /// is the near-invisible country in the screenshot that prompted this.
  /// 0.32 buys 2.17:1 on the dark ground and 2.56:1 on the light one — see
  /// the contrast tests, which hold the ratio rather than this number.
  static const double _lift = 0.32;

  Color _lifted(double amount) {
    final base = HSLColor.fromColor(ground);
    final direction = (1 - base.lightness) >= base.lightness ? 1 : -1;
    return base
        .withLightness((base.lightness + direction * amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// A province the app has not opened yet: present, legible, inert.
  Color get closedFill => _lifted(_lift);

  /// The open one. The brand mixed into the same lift rather than replacing
  /// it, so it reads as the same material lit up rather than a sticker.
  Color get openFill => Color.lerp(_lifted(_lift * 1.35), brand, 0.42)!;

  /// Edges, a further step in the same direction so a shape has an outline
  /// even where two provinces of the same state touch.
  Color get closedEdge => Color.lerp(closedFill, ink, 0.28)!;
  Color get openEdge => Color.lerp(openFill, brand, 0.65)!;

  /// The province under the finger.
  Color get selectedEdge => ink;
}

String buildProvinceCanvasStyle({
  required ProvinceCanvasColours colours,
  required String provincesGeoJson,
  String? selectedSlug,
}) {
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
        'paint': {'background-color': mapCssColour(colours.ground)},
      },
      {
        'id': provinceFillLayerId,
        'type': 'fill',
        'source': provinceSourceId,
        'paint': {
          'fill-color': [
            'case',
            ['get', 'open'],
            mapCssColour(colours.openFill),
            mapCssColour(colours.closedFill),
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
            mapCssColour(colours.openEdge),
            mapCssColour(colours.closedEdge),
          ],
          // An open province is drawn with a heavier edge than a closed
          // one. Weight is the cue that survives being colour-blind, being
          // outdoors, and being a 2 mm shape on a phone.
          'line-width': [
            'case',
            ['get', 'open'],
            2.0,
            1.0,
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
          'line-color': mapCssColour(colours.selectedEdge),
          'line-width': 3.5,
        },
      },
    ],
  };

  return jsonEncode(style);
}

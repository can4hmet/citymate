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

/// The always-present highlight layers, filtered to whichever province is
/// selected. See [selectionFilter].
///
/// Two of them: an outline alone was invisible against the land, which made
/// tapping a province look like nothing had happened.
const String provinceSelectedLayerId = 'province-selected';
const String provinceSelectedFillLayerId = 'province-selected-fill';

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
  const ProvinceCanvasColours({required this.brand});

  /// The brand, for the province that is open.
  final Color brand;

  /// The ground, in both themes.
  ///
  /// **The picker is always a dark canvas, whichever theme the app is in.**
  /// That is not an oversight, it is §2's own sentence: the city "looks like
  /// an island standing alone on a dark ground". The city map still follows
  /// the app's theme — that screen is a map of somewhere, this one is a
  /// picture of a country.
  static const Color ground = Color(0xFF090D15);

  /// The land.
  ///
  /// Two wrong answers came before this one, and they were wrong in opposite
  /// directions. The first painted the provinces in the app's own blue: one
  /// hue everywhere, the open city a slightly brighter patch of the same
  /// hue, nothing separating except luminance — a weather map. The second
  /// went to a printed-atlas off-white, which separated fine and belonged to
  /// a different application: cream land against this interface's near-black
  /// chrome is two products in one screen.
  ///
  /// This is the ground's own hue, several steps up. It sits *with* the
  /// interface rather than against it, and it leaves the brand blue as the
  /// only colour on the map — which is the whole job, because there is
  /// exactly one thing here you can act on.
  static const Color paper = Color(0xFF39414F);

  /// A province the app has not opened yet.
  Color get closedFill => paper;

  /// The open one — the only blue on the map, so it cannot be mistaken.
  Color get openFill => brand;

  /// Between two provinces. Lighter than the land, because on a dark map a
  /// border has to be the lit thing — drawing it darker on a mid-grey land
  /// makes 81 shapes look like one shape with cracks in it.
  Color get closedEdge => Color.lerp(paper, const Color(0xFF8B93A3), 0.55)!;
  Color get openEdge => Color.lerp(brand, ground, 0.35)!;

  /// The province under the finger: lit, and outlined in near-white so the
  /// tap is unmistakable even where the neighbour is the same tone.
  Color get selectedFill => Color.lerp(paper, const Color(0xFFFFFFFF), 0.22)!;
  Color get selectedEdge => const Color(0xFFEDF1F8);

  @override
  bool operator ==(Object other) =>
      other is ProvinceCanvasColours && other.brand == brand;

  @override
  int get hashCode => brand.hashCode;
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
        'paint': {'background-color': mapCssColour(ProvinceCanvasColours.ground)},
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
        'id': provinceSelectedFillLayerId,
        'type': 'fill',
        'source': provinceSourceId,
        'filter': selectionFilter(selectedSlug),
        'paint': {'fill-color': mapCssColour(colours.selectedFill)},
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
            2.2,
            0.9,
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

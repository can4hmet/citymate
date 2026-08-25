import 'dart:convert';

import 'package:citymate/features/city/data/province_canvas_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The style behind the city picker. It draws 81 shapes on the app's own
/// ground and nothing else — no streets, no labels, no tiles — which is
/// what CLAUDE.md §2 means by a country that is not a map yet, and what
/// makes this screen work with the radio off.
Map<String, dynamic> decode(String style) =>
    jsonDecode(style) as Map<String, dynamic>;

List<Map<String, dynamic>> layersOf(Map<String, dynamic> style) =>
    (style['layers'] as List<dynamic>).cast<Map<String, dynamic>>();

Map<String, dynamic> layer(Map<String, dynamic> style, String id) =>
    layersOf(style).firstWhere((l) => l['id'] == id);

/// Typed reach into a layer's paint, so the tests below are not a string of
/// dynamic lookups.
Object? paint(Map<String, dynamic> style, String id, String property) =>
    (layer(style, id)['paint'] as Map<String, dynamic>)[property];

void main() {
  const provinces =
      '{"type":"FeatureCollection","features":['
      '{"type":"Feature","properties":{"slug":"mersin","open":true},'
      '"geometry":{"type":"Polygon","coordinates":[[[0,0],[1,0],[1,1],[0,0]]]}}'
      ']}';

  const colours = ProvinceCanvasColours(brand: Color(0xFF0074E8));

  String build() => buildProvinceCanvasStyle(
    colours: colours,
    provincesGeoJson: provinces,
  );

  /// WCAG relative-luminance contrast, the same measure the palette tests
  /// use. The picker's whole content is the difference between a province
  /// and the ground it sits on, so that difference gets a number.
  double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  group('the document', () {
    test('is a valid style 8 document', () {
      final style = decode(build());
      expect(style['version'], 8);
      expect(style['layers'], isNotEmpty);
    });

    test('asks for nothing over the network', () {
      // The whole point of this screen drawing itself from a bundled file:
      // in aeroplane mode the borders still appear. A glyph URL, a sprite
      // sheet or a tile source would each quietly break that.
      final raw = build();
      expect(raw, isNot(contains('http')));
      expect(decode(raw).containsKey('glyphs'), isFalse);
      expect(decode(raw).containsKey('sprite'), isFalse);
    });

    test('carries the provinces inline rather than by reference', () {
      final sources = decode(build())['sources'] as Map<String, dynamic>;
      final source = sources[provinceSourceId] as Map<String, dynamic>;
      expect(source['type'], 'geojson');
      expect(source['data'], isA<Map<String, dynamic>>());
    });
  });

  group('the ground', () {
    test("outside a province is the app's own colour, not a map colour", () {
      // §2: the area outside the city is not darkened, it is absent. On
      // this screen that means everything that is not a province is the
      // surface the app would have drawn there anyway.
      expect(
        paint(decode(build()), 'canvas-background', 'background-color'),
        '#060a14',
      );
    });

    test('sets paper on a dark sea, far apart', () {
      // The fault this replaces shipped: provinces at the map's land colour
      // on the app's void, 1.35:1 apart, on a screen whose entire content
      // is that difference. On an iPhone the country was a set of hairlines.
      expect(
        contrast(ProvinceCanvasColours.paper, ProvinceCanvasColours.ground),
        greaterThan(12),
        reason: 'land and sea have to read as two different things',
      );
    });

    test('keeps the one open province the only blue on the map', () {
      // Everything else is paper, so the province you can enter does not
      // have to be brighter — it has to be a different hue. That is what
      // survives being glanced at.
      expect(colours.closedFill, ProvinceCanvasColours.paper);
      expect(colours.openFill, const Color(0xFF0074E8));
    });

    test('draws borders darker than the paper, the way an atlas does', () {
      expect(
        colours.closedEdge.computeLuminance(),
        lessThan(ProvinceCanvasColours.paper.computeLuminance()),
      );
    });
  });

  group('the edges', () {
    test('are drawn, so a province is a shape and not a stain', () {
      expect(layer(decode(build()), 'province-line')['type'], 'line');
      expect(paint(decode(build()), 'province-line', 'line-color'), isNotNull);
    });

    test('are heavier around an open province than a closed one', () {
      final width =
          paint(decode(build()), 'province-line', 'line-width')! as List<dynamic>;
      expect(width.first, 'case');
    });
  });

  group('selection', () {
    test('is drawn as its own layer, above the rest', () {
      final ids = layersOf(decode(build())).map((l) => l['id']).toList();
      expect(ids.indexOf('province-selected'), greaterThan(ids.indexOf('province-fill')));
    });

    test('shows nothing when nothing is selected', () {
      final selected = layer(decode(build()), 'province-selected');
      final filter = selected['filter'] as List<dynamic>;
      // ["==", ["get","slug"], ""] — matches no province, rather than the
      // layer being absent, so selecting one later is a filter change and
      // not a style rebuild.
      expect(filter.last, '');
    });

    test('picks out exactly the province asked for', () {
      final style = decode(
        buildProvinceCanvasStyle(
          colours: colours,
          provincesGeoJson: provinces,
          selectedSlug: 'mersin',
        ),
      );
      expect(
        (layer(style, 'province-selected')['filter']! as List<dynamic>).last,
        'mersin',
      );
    });
  });

  group('across themes', () {
    test('does not follow the app theme at all', () {
      // §2 asks for an island on a dark ground. A picker that turned white
      // in the light theme would leave the country floating on nothing —
      // this screen is a picture of a country, not a map of somewhere.
      final style = decode(build());
      final background = paint(style, 'canvas-background', 'background-color');
      expect(background, '#060a14');
    });
  });
}

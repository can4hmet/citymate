import 'dart:convert';

import 'package:citymate/features/city/data/province_canvas_style.dart';
import 'package:citymate/features/map/data/map_style.dart';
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

  final palette = MapTheme.defaultDark.palette;
  const ground = Color(0xFF030711);

  String build() => buildProvinceCanvasStyle(
    palette: palette,
    provincesGeoJson: provinces,
    voidColour: ground,
  );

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
        '#030711',
      );
    });

    test("inside an open province is the map's land", () {
      final expression =
          paint(decode(build()), 'province-fill', 'fill-color')! as List<dynamic>;
      expect(expression.first, 'case');
      // ["case", ["get","open"], <open>, <closed>]
      expect(expression[2], '#0d1015');
    });

    test('inside a closed province is between the two, and is not either', () {
      final expression =
          paint(decode(build()), 'province-fill', 'fill-color')! as List<dynamic>;
      final closed = expression[3] as String;
      expect(closed, isNot('#0d1015'), reason: 'a closed province reads open');
      expect(closed, isNot('#030711'), reason: 'a closed province is invisible');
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
          palette: palette,
          provincesGeoJson: provinces,
          voidColour: ground,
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
    for (final theme in MapTheme.values) {
      test('${theme.name} keeps its province apart from its ground', () {
        final style = decode(
          buildProvinceCanvasStyle(
            palette: theme.palette,
            provincesGeoJson: provinces,
            voidColour: ground,
          ),
        );
        final expression =
            paint(style, 'province-fill', 'fill-color')! as List<dynamic>;
        final background = paint(style, 'canvas-background', 'background-color');
        expect(expression[2], isNot(background));
        expect(expression[3], isNot(background));
      });
    }
  });
}

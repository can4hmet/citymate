import 'dart:convert';
import 'dart:math' as math;

import 'package:citymate/features/map/data/map_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG relative-luminance contrast between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double lightnessOf(Color colour) => HSLColor.fromColor(colour).lightness;

/// Parses the `#rrggbb` and `rgba(r,g,b,a)` forms [buildMapStyle] emits.
Color parseStyleColour(String value) {
  if (value.startsWith('#')) {
    return Color(0xFF000000 | int.parse(value.substring(1), radix: 16));
  }
  final parts = value
      .substring(value.indexOf('(') + 1, value.indexOf(')'))
      .split(',')
      .map((p) => p.trim())
      .toList();
  return Color.fromRGBO(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
    double.parse(parts[3]),
  );
}

/// Source layers that would put someone else's businesses on our map. §2
/// says every point on it is CityMate's own data.
const Set<String> foreignPoiLayers = {'poi', 'poi_label', 'aerodrome_label'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String base;

  setUpAll(() async {
    base = await rootBundle.loadString('assets/map/openfreemap_base.json');
  });

  Map<String, dynamic> styleFor(MapTheme theme) =>
      jsonDecode(buildMapStyle(base, theme.palette)) as Map<String, dynamic>;

  List<Map<String, dynamic>> layersOf(Map<String, dynamic> style) =>
      (style['layers'] as List<dynamic>).cast<Map<String, dynamic>>();

  Map<String, dynamic> layer(Map<String, dynamic> style, String id) =>
      layersOf(style).firstWhere((l) => l['id'] == id);

  Color paintOf(Map<String, dynamic> style, String layerId, String property) =>
      parseStyleColour(
        (layer(style, layerId)['paint'] as Map<String, dynamic>)[property]
            as String,
      );

  for (final satellite in [false, true]) {
    test(
      'scales every map label once without changing geometry, satellite=$satellite',
      () {
        for (final theme in MapTheme.values) {
          List<Map<String, dynamic>> layers(TextScaler scaler) => layersOf(
            jsonDecode(
                  buildMapStyle(
                    base,
                    theme.palette,
                    satellite: satellite,
                    textScaler: scaler,
                  ),
                )
                as Map<String, dynamic>,
          );
          final original = layers(TextScaler.noScaling);
          final enlarged = layers(const TextScaler.linear(2.16));
          final labels = <String>[];
          for (final item in original.where((l) => l['type'] == 'symbol')) {
            final layout = item['layout'] as Map<String, dynamic>;
            final size = layout['text-size'] as num;
            layout['text-size'] = size * 2.16;
            labels.add(item['id'] as String);
          }
          expect(
            labels,
            containsAll([
              'highway_name_other',
              'place_suburb',
              'place_city_large',
            ]),
          );
          expect(enlarged, original);
        }
      },
    );
  }

  group('the pinned basemap', () {
    test('carries no colour of its own', () {
      // The whole arrangement rests on this: if a hex value ever survives
      // into the asset, that layer stops following the palette and the
      // themes start disagreeing with each other one layer at a time.
      for (final smell in ['rgb(', 'rgba(', 'hsl(', 'hsla(', '"#']) {
        expect(
          base.contains(smell),
          isFalse,
          reason: 'a colour literal ($smell) survived into the pinned base',
        );
      }
    });

    test('names a role for every colour it expects', () {
      final layers = layersOf(jsonDecode(base) as Map<String, dynamic>);
      final roles = <String>{};
      for (final l in layers) {
        final metadata = l['metadata'] as Map<String, dynamic>?;
        final named = metadata?['citymate:roles'] as Map<String, dynamic>?;
        if (named != null) roles.addAll(named.values.cast<String>());
      }
      expect(roles, isNotEmpty);
      for (final role in roles) {
        expect(
          MapTheme.defaultDark.palette[role],
          isNotNull,
          reason:
              'the base asks for the role "$role", which MapPalette does '
              'not define',
        );
      }
    });

    test("puts nobody else's businesses on the map", () {
      final layers = layersOf(jsonDecode(base) as Map<String, dynamic>);
      final foreign = layers
          .where((l) => foreignPoiLayers.contains(l['source-layer']))
          .map((l) => l['id'])
          .toList();
      expect(foreign, isEmpty);
    });
  });

  group('every theme', () {
    for (final theme in MapTheme.values) {
      group(theme.name, () {
        test('produces a complete style document', () {
          final style = styleFor(theme);
          expect(style['version'], 8);
          expect(style['sources'], contains('openmaptiles'));
          expect(style['glyphs'], isA<String>());
          expect(style['sprite'], isA<String>());
          expect(layersOf(style), isNotEmpty);
        });

        test('leaves no layer unpainted', () {
          final style = styleFor(theme);
          for (final l in layersOf(style)) {
            final metadata = l['metadata'] as Map<String, dynamic>?;
            final roles = metadata?['citymate:roles'] as Map<String, dynamic>?;
            if (roles == null) continue;
            final paint = l['paint'] as Map<String, dynamic>?;
            for (final property in roles.keys) {
              expect(
                paint?[property],
                isA<String>(),
                reason: '${l['id']} never got its $property',
              );
            }
          }
        });

        test('grounds the map in its own land token', () {
          expect(
            paintOf(styleFor(theme), 'background', 'background-color'),
            theme.land,
          );
          expect(paintOf(styleFor(theme), 'water', 'fill-color'), theme.water);
        });

        test('lights the road network above the ground', () {
          // The one rule the whole derivation rests on. If a theme is ever
          // added with a main road darker than its land, every derived
          // colour in this file points the wrong way.
          final style = styleFor(theme);
          final land = paintOf(style, 'background', 'background-color');
          final road = paintOf(style, 'highway_motorway_inner', 'line-color');
          final minor = paintOf(style, 'highway_minor', 'line-color');
          expect(lightnessOf(road), greaterThan(lightnessOf(land)));
          expect(lightnessOf(minor), greaterThan(lightnessOf(land)));
          expect(lightnessOf(minor), lessThan(lightnessOf(road)));
        });

        test('separates built-up area from bare ground either way', () {
          // Riding the ground-to-road axis put this step at 0.05 of the
          // light theme's lightness range, and on a device the light map
          // came out a wash of near-whites with no blocks in it. An area
          // tint is an absolute step now, taken in whichever direction the
          // ground has room, so it lands with the same weight in a theme
          // whose axis is five times wider.
          final style = styleFor(theme);
          final land = paintOf(style, 'background', 'background-color');
          final raised = paintOf(style, 'landuse_residential', 'fill-color');
          final gap = (lightnessOf(raised) - lightnessOf(land)).abs();
          expect(gap, greaterThan(0.025), reason: 'built-up area vanishes');

          final headroomUp = 1 - lightnessOf(land);
          final expectedLighter = headroomUp >= lightnessOf(land);
          expect(
            lightnessOf(raised) > lightnessOf(land),
            expectedLighter,
            reason: 'the area tint moved into the side with no room',
          );
        });

        test('keeps its labels readable over the ground', () {
          final style = styleFor(theme);
          final land = paintOf(style, 'background', 'background-color');
          final label = paintOf(style, 'place_town', 'text-color');
          expect(contrast(label, land), greaterThanOrEqualTo(4.5));
        });

        test('carries no basemap business labels through', () {
          final foreign = layersOf(
            styleFor(theme),
          ).where((l) => foreignPoiLayers.contains(l['source-layer'])).toList();
          expect(foreign, isEmpty);
        });
      });
    }
  });

  group('the road casing', () {
    test('is drawn only where the road cannot separate itself', () {
      // A light map has near-white roads on near-white ground and needs a
      // line to show a road's shape; a dark map does not, and drawing one
      // there only muddies a ribbon that already reads.
      final light = styleFor(MapTheme.defaultLight);
      final lightLand = paintOf(light, 'background', 'background-color');
      final lightCasing = paintOf(
        light,
        'highway_motorway_casing',
        'line-color',
      );
      expect(lightnessOf(lightCasing), lessThan(lightnessOf(lightLand)));

      final dark = styleFor(MapTheme.defaultDark);
      expect(
        paintOf(dark, 'highway_motorway_casing', 'line-color'),
        paintOf(dark, 'highway_motorway_inner', 'line-color'),
      );
    });
  });

  test('only the two palettes matching app brightness are available', () {
    expect(MapTheme.values, [MapTheme.defaultLight, MapTheme.defaultDark]);
    expect(MapTheme.defaultFor(Brightness.light), MapTheme.defaultLight);
    expect(MapTheme.defaultFor(Brightness.dark), MapTheme.defaultDark);
  });

  group('buildMapStyle', () {
    test('can paint the same base twice without wearing it out', () {
      final once = buildMapStyle(base, MapTheme.defaultDark.palette);
      final twice = buildMapStyle(base, MapTheme.defaultDark.palette);
      expect(once, twice);
    });

    test('refuses a role it cannot name rather than guessing', () {
      const broken = '''
{"version":8,"sources":{},"layers":[
  {"id":"invented","type":"background",
   "metadata":{"citymate:roles":{"background-color":"chartreuse"}}}]}
''';
      expect(
        () => buildMapStyle(broken, MapTheme.defaultDark.palette),
        throwsA(
          isA<UnknownMapRole>()
              .having((e) => e.role, 'role', 'chartreuse')
              .having((e) => e.layerId, 'layerId', 'invented'),
        ),
      );
    });
  });
}

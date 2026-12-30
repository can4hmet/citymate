import 'dart:convert';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'fake_map_surface.dart';

/// Mersin, roughly, which is the only city the pilot opens.
const mersin = CameraPosition(target: LatLng(36.72829, 33.74510), zoom: 8);

Color backgroundOf(String styleJson) {
  final style = jsonDecode(styleJson) as Map<String, dynamic>;
  final layers = (style['layers'] as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final background = layers.firstWhere((l) => l['id'] == 'background');
  final value =
      (background['paint'] as Map<String, dynamic>)['background-color']
          as String;
  return Color(0xFF000000 | int.parse(value.substring(1), radix: 16));
}

void main() {
  late FakeMapSurface fake;

  setUp(() => fake = FakeMapSurface());

  Future<void> pumpMap(
    WidgetTester tester, {
    ThemeMode mode = ThemeMode.light,
    LatLngBounds? bounds,
    bool reduceMotion = false,
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [mapSurfaceBuilderProvider.overrideWithValue(fake.build)],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: Scaffold(
              body: CityMapView(
                initialCamera: mersin,
                cameraBounds: bounds,
              ),
            ),
          ),
        ),
      ),
    );
    // The skeleton is read off the bundle, so the first frame has no map.
    await tester.pump();
  }

  testWidgets('asks for a map once the basemap skeleton has been read', (
    tester,
  ) async {
    await pumpMap(tester);
    expect(fake.wasBuilt, isTrue);
    expect(find.byKey(const Key('fake-map-surface')), findsOneWidget);
  });

  testWidgets('opens a light map under a light app', (tester) async {
    await pumpMap(tester);
    expect(backgroundOf(fake.last.styleJson), MapTheme.defaultLight.land);
  });

  testWidgets('opens a dark map under a dark app', (tester) async {
    await pumpMap(tester, mode: ThemeMode.dark);
    expect(backgroundOf(fake.last.styleJson), MapTheme.defaultDark.land);
  });

  testWidgets('the mounted map follows changes to the app brightness', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    platform.platformBrightnessTestValue = Brightness.light;
    await pumpMap(tester, mode: ThemeMode.system);
    final state = tester.state(find.byType(CityMapView));
    expect(backgroundOf(fake.last.styleJson), MapTheme.defaultLight.land);

    for (final brightness in [Brightness.dark, Brightness.light]) {
      platform.platformBrightnessTestValue = brightness;
      await tester.pumpAndSettle();
      final land = MapTheme.defaultFor(brightness).land;
      expect(tester.state(find.byType(CityMapView)), same(state));
      expect(backgroundOf(fake.last.styleJson), land);
      expect(fake.last.loadColour, land);
    }
  });

  testWidgets('paints the ground before the map has anything to show', (
    tester,
  ) async {
    await pumpMap(tester, mode: ThemeMode.dark);
    final ground = tester.widget<ColoredBox>(
      find
          .ancestor(
            of: find.byKey(const Key('fake-map-surface')),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(ground.color, MapTheme.defaultDark.land);
    expect(fake.last.loadColour, MapTheme.defaultDark.land);
  });

  testWidgets('fades the map in once it has loaded', (tester) async {
    await pumpMap(tester);
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      0,
    );
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).duration,
      const Duration(milliseconds: 420),
    );

    fake.finishLoading();
    await tester.pump();
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      1,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('arrives without the fade when motion is reduced', (
    tester,
  ) async {
    await pumpMap(tester, reduceMotion: true);
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).duration,
      Duration.zero,
    );
    fake.finishLoading();
    await tester.pump();
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      1,
    );
  });

  testWidgets('hands the camera and its cage straight through', (tester) async {
    final bounds = LatLngBounds(
      southwest: const LatLng(36.02006, 32.55750),
      northeast: const LatLng(37.43564, 35.15143),
    );
    await pumpMap(tester, bounds: bounds);
    expect(fake.last.initialCamera, mersin);
    expect(fake.last.cameraBounds, bounds);
  });

  testWidgets('leaves the camera free when no cage is given', (tester) async {
    await pumpMap(tester);
    expect(fake.last.cameraBounds, isNull);
  });

  testWidgets('fills a small phone without overflowing', (tester) async {
    await pumpMap(tester, size: const Size(320, 568));
    fake.finishLoading();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byKey(const Key('fake-map-surface')));
    expect(size.width, 320);
  });

  group('zoomPreferenceFor', () {
    // `MapLibreMap` is a platform view a widget test cannot safely pump
    // (see `FakeMapSurface`'s own doc comment), so the range the surface
    // works out for it is checked directly rather than by reading it back
    // off a rendered `MapLibreMap`.
    MapSurfaceSpec specFor({
      bool zoomEnabled = true,
      double? minZoom,
      double? maxZoom,
    }) => MapSurfaceSpec(
      styleJson: '{}',
      initialCamera: mersin,
      onReady: () {},
      zoomEnabled: zoomEnabled,
      minZoom: minZoom,
      maxZoom: maxZoom,
    );

    test('clamps to the given range when both bounds are set', () {
      final preference = zoomPreferenceFor(
        specFor(minZoom: 7.85, maxZoom: 18),
      );
      expect(preference.minZoom, 7.85);
      expect(preference.maxZoom, 18);
    });

    test('stays unbounded when zoom is enabled but no range is given', () {
      final preference = zoomPreferenceFor(specFor());
      expect(preference, MinMaxZoomPreference.unbounded);
    });

    test(
      'locks to the initial camera zoom when zoomEnabled is false, '
      'regardless of any minZoom/maxZoom set alongside it',
      () {
        final preference = zoomPreferenceFor(
          specFor(zoomEnabled: false, minZoom: 3, maxZoom: 10),
        );
        expect(preference.minZoom, mersin.zoom);
        expect(preference.maxZoom, mersin.zoom);
      },
    );
  });
}

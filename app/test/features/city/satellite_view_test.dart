import 'dart:async';
import 'dart:typed_data';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/city/presentation/screens/city_screen.dart';
import 'package:citymate/features/map/application/map_view_mode.dart';
import 'package:citymate/features/map/data/satellite.dart';
import 'package:citymate/features/map/presentation/widgets/map_scale_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_surface.dart';
import '../../support/geo_fixtures.dart';

void main() {
  setUpAll(loadGeoFixtures);
  late SharedPreferences prefs;
  late ProviderContainer scope;
  late Completer<SatelliteImage> request;
  var calls = 0;
  Future<void> show(
    WidgetTester t, {
    bool satellite = false,
    bool small = false,
  }) async {
    calls = 0;
    request = Completer<SatelliteImage>();
    SharedPreferences.setMockInitialValues({
      'map_view': satellite ? 'satellite' : 'street',
    });
    prefs = await SharedPreferences.getInstance();
    await t.binding.setSurfaceSize(
      small ? const Size(320, 590) : const Size(390, 844),
    );
    addTearDown(() => t.binding.setSurfaceSize(null));
    scope = ProviderContainer(
      overrides: [
        ...geoOverrides,
        fakeMapSurface,
        sharedPreferencesProvider.overrideWithValue(prefs),
        satelliteImageProvider.overrideWith((ref, city) {
          calls++;
          return request.future;
        }),
      ],
    );
    addTearDown(scope.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(
          theme: small ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 1.8 : 1),
              disableAnimations: small,
            ),
            child: child!,
          ),
          home: const CityScreen(slug: 'mersin'),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  SatelliteImage photo() =>
      SatelliteImage(testProvinceAtlas.bySlug('mersin')!, Uint8List(0));

  testWidgets(
    'temporary switch keeps map, camera, location, mask and saved mode',
    (t) async {
      await show(t);
      expect(calls, 0);
      final before = FakeMapSurface.lastSpec!;
      final surface = t.state(find.byType(FakeMapSurface));
      final moved = CameraPosition(
        target: before.initialCamera.target,
        zoom: 15,
      );
      before.onCameraMove!(moved);
      await t.pump();
      await t.tap(find.text('Uydu'));
      await t.pump();
      expect(calls, 1);
      expect(FakeMapSurface.lastSpec!.satellite, isNull);
      request.complete(photo());
      await t.pumpAndSettle();
      final after = FakeMapSurface.lastSpec!;
      expect(after.satellite?.province.slug, 'mersin');
      final bar = find.byType(MapScaleBar);
      expect(t.widget<MapScaleBar>(bar).camera, moved);
      expect(
        t.getRect(bar).overlaps(t.getRect(find.textContaining('Copernicus'))),
        isFalse,
      );
      expect(after.initialCamera, before.initialCamera);
      expect(after.cameraBounds, before.cameraBounds);
      expect(after.showLocation, before.showLocation);
      expect(after.styleJson, isNot(before.styleJson));
      expect(after.styleJson, contains('text-halo-width'));
      expect(find.textContaining('Copernicus'), findsOneWidget);
      expect(prefs.getString('map_view'), 'street');
      await t.tap(find.text('Sokak'));
      await t.pumpAndSettle();
      expect(FakeMapSurface.lastSpec!.styleJson, before.styleJson);
      expect(t.state(find.byType(FakeMapSurface)), same(surface));
      expect(t.widget<MapScaleBar>(bar).camera, moved);
      expect(find.textContaining('Copernicus'), findsNothing);
    },
  );

  testWidgets('failed network check keeps saved satellite and allows retry', (
    t,
  ) async {
    await show(t, satellite: true);
    request.completeError(TimeoutException('offline'));
    await t.pumpAndSettle();
    expect(find.textContaining('Sokak görünümü'), findsOneWidget);
    expect(find.text('Uydu'), findsOneWidget);
    expect(FakeMapSurface.lastSpec!.satellite, isNull);
    expect(prefs.getString('map_view'), 'satellite');
    request = Completer<SatelliteImage>()..complete(photo());
    await t.tap(find.text('Uydu'));
    await t.pumpAndSettle();
    expect(FakeMapSurface.lastSpec!.satellite, isNotNull);
  });

  testWidgets('native failure returns to street without losing preference', (
    t,
  ) async {
    await show(t, small: true, satellite: true);
    request.complete(photo());
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final current = FakeMapSurface.lastSpec!;
    expect(find.bySemanticsLabel('Sokak görünümüne geç'), findsOneWidget);
    current.onSatelliteError!();
    await t.pumpAndSettle();
    expect(FakeMapSurface.lastSpec!.satellite, isNull);
    expect(prefs.getString('map_view'), 'satellite');
    expect(t.takeException(), isNull);
  });

  testWidgets('cancelled load and a late error cannot replace a newer choice', (
    t,
  ) async {
    await show(t);
    await t.tap(find.text('Uydu'));
    await t.pump();
    await t.tap(find.text('Sokak'));
    request.complete(photo());
    await t.pumpAndSettle();
    expect(FakeMapSurface.lastSpec!.satellite, isNull);
    await scope.read(mapViewModeProvider.notifier).save(MapViewMode.satellite);
    await t.pumpAndSettle();
    final stale = FakeMapSurface.lastSpec!.onSatelliteError!;
    await t.tap(find.text('Sokak'));
    await t.pumpAndSettle();
    request = Completer<SatelliteImage>()..complete(photo());
    await t.tap(find.text('Uydu'));
    await t.pumpAndSettle();
    stale();
    await t.pumpAndSettle();
    expect(FakeMapSurface.lastSpec!.satellite, isNotNull);
  });
}

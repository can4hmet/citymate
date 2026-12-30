import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/city/data/city_mask.dart';
import 'package:citymate/features/city/presentation/screens/city_screen.dart';
import 'package:citymate/features/discovery/application/discovery_controller.dart';
import 'package:citymate/features/map/presentation/widgets/map_scale_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_surface.dart';
import '../../support/geo_fixtures.dart';

class _PublishedFeed extends DiscoveryFeed<PublishedPlace> {
  _PublishedFeed() : super((_, _, _) async => []);

  @override
  PageSlice<PublishedPlace> build() => const PageSlice([
    (
      id: 'hospital',
      name: 'Konum',
      address: 'Test adresi',
      latitude: 36.8,
      longitude: 34.6,
    ),
  ]);

  void hide() => state = const AsyncData(PageSlice([]));

  void fail() => state = AsyncError(StateError('offline'), StackTrace.current);
}

void main() {
  setUpAll(loadGeoFixtures);
  Future<_PublishedFeed> pumpCity(WidgetTester t, String slug) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final feed = _PublishedFeed();
    FakeMapSurface.lastSpec = null;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...geoOverrides,
          fakeMapSurface,
          sharedPreferencesProvider.overrideWithValue(prefs),
          cityPlacesProvider((city: slug, query: '')).overrideWith(() => feed),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: CityScreen(slug: slug),
        ),
      ),
    );
    await t.pumpAndSettle();
    return feed;
  }

  testWidgets(
    'Blocking a publication removes both the marker and list action',
    (t) async {
      final feed = await pumpCity(t, 'mersin');
      expect(find.text('Hastaneler'), findsOneWidget);
      final before = FakeMapSurface.lastSpec!;
      expect(before.styleJson, contains(cityPlacesSourceId));
      expect(before.tappableLayers, [cityPlacesLayerId]);
      feed.hide();
      await t.pumpAndSettle();
      expect(find.text('Hastaneler'), findsNothing);
      expect(
        FakeMapSurface.lastSpec!.styleJson,
        isNot(contains(cityPlacesSourceId)),
      );
      before.onFeatureTap!({'place_id': 'hospital'});
      await t.pumpAndSettle();
      expect(find.byKey(const Key('city-rail')), findsOneWidget);
    },
  );

  testWidgets('scale leaves room for the hospital action and attribution', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    t.platformDispatcher.textScaleFactorTestValue = 2.16;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final feed = await pumpCity(t, 'mersin');
    final bar = find.byType(MapScaleBar);
    final first = t.getRect(bar);
    final action = t.getRect(find.bySubtype<FilledButton>());
    expect(first.bottom, lessThan(action.top));
    expect(action.right, lessThanOrEqualTo(320 - 48));
    expect(find.text('Hastaneler').hitTestable(), findsOneWidget);
    feed.fail();
    await t.pumpAndSettle();
    final retry = t.getRect(find.bySubtype<FilledButton>());
    expect(t.getRect(bar).bottom, lessThan(retry.top));
    expect(retry.right, lessThanOrEqualTo(320 - 48));
    expect(
      find.text('Hastaneleri yeniden yükle').hitTestable(),
      findsOneWidget,
    );
    await t.tap(find.text('Hastaneleri yeniden yükle'));
    await t.pumpAndSettle();
    expect(find.text('Hastaneler'), findsOneWidget);
    feed.hide();
    await t.pumpAndSettle();
    expect(t.getRect(bar).bottom, greaterThan(first.bottom));
    expect(t.getRect(bar).right, lessThanOrEqualTo(320 - 48));
    expect(t.takeException(), isNull);
  });

  testWidgets('The pilot layer and list stay off in other cities', (t) async {
    await pumpCity(t, 'kahramanmaras');
    expect(find.text('Hastaneler'), findsNothing);
    expect(FakeMapSurface.lastSpec!.tappableLayers, isEmpty);
  });
}

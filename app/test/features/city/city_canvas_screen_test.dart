import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/city/application/selected_city_controller.dart';
import 'package:citymate/features/city/data/province_canvas_style.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/city/presentation/screens/city_canvas_screen.dart';
import 'package:citymate/features/city/presentation/screens/city_screen.dart';
import 'package:citymate/features/city/presentation/widgets/province_canvas.dart';
import 'package:citymate/features/city/presentation/widgets/search_results_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_surface.dart';
import '../../support/geo_fixtures.dart';

/// The city picker, driven the way someone actually drives it.
///
/// The map itself is faked ([FakeMapSurface]) — hit-testing a rendered
/// polygon is MapLibre's job and there is nothing to learn from re-proving
/// it here. What the screen *does* about a tap, a query, or a province that
/// is not open yet is what these hold.
void main() {
  setUpAll(loadGeoFixtures);
  setUp(() => FakeMapSurface.lastSpec = null);

  Future<ProviderContainer> pumpPicker(
    WidgetTester tester, {
    Size size = const Size(412, 915),
    double textScale = 1.0,
    ThemeMode themeMode = ThemeMode.dark,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        fakeMapSurface,
        ...geoOverrides,
      ],
    );
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: AppRoutes.citySelect,
      routes: [
        GoRoute(
          path: AppRoutes.citySelect,
          builder: (context, state) => const CityCanvasScreen(),
        ),
        GoRoute(
          path: AppRoutes.city,
          builder: (context, state) =>
              CityScreen(slug: state.pathParameters[AppRoutes.citySlugParam]!),
        ),
        GoRoute(
          path: AppRoutes.account,
          builder: (context, state) => const Scaffold(body: Text('hesap')),
        ),
        GoRoute(
          path: AppRoutes.legalDocument,
          builder: (context, state) => const Scaffold(body: Text('belge')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          routerConfig: router,
          // Text scale is applied *on top of* the ambient MediaQuery, not
          // instead of it. Building a fresh MediaQueryData here — which is
          // what this used to do — hands the tree a size of zero, and every
          // layout test then passes by measuring nothing at all.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('opening', () {
    testWidgets('names itself without captioning the map', (tester) async {
      await pumpPicker(tester);
      // A quiet pill, not a heading. "Hangi şehirdesiniz?" set across the
      // top of a map of Turkey with a search box under it was a caption
      // for something already obvious, and it cost 132pt of country.
      expect(find.text('Şehir seçin'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      // The legal links used to sit here, lying across the middle of
      // Anatolia on the one screen whose subject is the country under
      // them. They belong in Hesabım, not on the map.
      expect(find.text('Gizlilik Politikası'), findsNothing);
    });

    testWidgets('frames the whole country, and cages the camera to it', (
      tester,
    ) async {
      await pumpPicker(tester);
      final spec = FakeMapSurface.lastSpec!;
      expect(spec.cameraBounds, isNotNull);
      // Fitted to the country's height, not its width, so the shapes are
      // big enough to name and to hit. That lands a zoom or two closer in
      // than fitting the whole country would.
      expect(spec.initialCamera.zoom, greaterThan(4));
      expect(spec.initialCamera.zoom, lessThan(7));
      expect(spec.initialCamera.target.longitude, closeTo(35, 2));
    });

    testWidgets('is dragged, not pinched', (tester) async {
      await pumpPicker(tester);
      expect(FakeMapSurface.lastSpec!.zoomEnabled, isFalse);
    });

    testWidgets('sits dead centre, because it can be nowhere else', (
      tester,
    ) async {
      // The country is fitted to the full screen height, so it measures
      // exactly one viewport north to south and the cage — its own bounds —
      // leaves the camera no vertical slack. That is what locks the map to
      // one axis without a gesture ever having to be intercepted, which a
      // platform view would not allow anyway.
      await pumpPicker(tester);
      final centre = centreOf(
        unionOf(testProvinceAtlas.provinces.map((p) => p.bounds)),
      );
      final target = FakeMapSurface.lastSpec!.initialCamera.target;
      expect(target.latitude, closeTo(centre.latitude, 0.001));
      expect(target.longitude, closeTo(centre.longitude, 0.001));
    });

    testWidgets('draws no selection until there is one', (tester) async {
      await pumpPicker(tester);
      final filter =
          FakeMapSurface.lastSpec!.layerFilters[provinceSelectedLayerId]!;
      expect(filter.last, '');
    });
  });

  group('searching', () {
    testWidgets('finds a province typed without its Turkish letters', (
      tester,
    ) async {
      await pumpPicker(tester);
      await tester.enterText(find.byType(TextField), 'sirnak');
      await tester.pumpAndSettle();

      // The name is rich text now: the typed part is picked out in a
      // heavier weight, so a result says why it matched.
      expect(find.text('Şırnak', findRichText: true), findsOneWidget);
      expect(find.text('Adana', findRichText: true), findsNothing);
      // And the map is still there behind the results, which is the whole
      // point of the panel.
      expect(find.byType(ProvinceCanvas), findsOneWidget);
    });

    testWidgets('says so when nothing matches, rather than showing a blank', (
      tester,
    ) async {
      await pumpPicker(tester);
      await tester.enterText(find.byType(TextField), 'kopenhag');
      await tester.pumpAndSettle();

      expect(find.textContaining('kopenhag'), findsWidgets);
      expect(find.byType(ProvinceCanvas), findsOneWidget);
    });

    testWidgets('clears back to the map', (tester) async {
      await pumpPicker(tester);
      await tester.enterText(find.byType(TextField), 'mersin');
      await tester.pumpAndSettle();
      expect(find.text('Mersin', findRichText: true), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Aramayı temizle'));
      await tester.pumpAndSettle();
      expect(find.text('Mersin', findRichText: true), findsNothing);
    });
  });

  group('the list', () {
    testWidgets('is a full alternative, reachable in one tap', (tester) async {
      await pumpPicker(tester);
      await tester.tap(find.bySemanticsLabel('Liste görünümüne geç'));
      await tester.pumpAndSettle();

      expect(find.text('Adana'), findsOneWidget);
      // Turkish order, so Çanakkale is not exiled below Zonguldak.
      expect(find.text('Adıyaman'), findsOneWidget);
    });

    testWidgets('says a closed province is closed instead of ignoring it', (
      tester,
    ) async {
      // §1.6: nothing on this screen may swallow a tap.
      await pumpPicker(tester);
      await tester.enterText(find.byType(TextField), 'adana');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ResultRow));
      await tester.pumpAndSettle();

      expect(find.text('Yakında'), findsOneWidget);
      expect(find.text('Bu şehri aç'), findsNothing);
      // The field steps aside once something is chosen.
      expect(find.byType(TextField), findsNothing);
    });
  });

  group('choosing a city', () {
    testWidgets('a tap on the map opens a card rather than jumping', (
      tester,
    ) async {
      await pumpPicker(tester);
      FakeMapSurface.tapFeature(const {'slug': 'mersin'});
      await tester.pumpAndSettle();

      expect(find.text('Mersin'), findsOneWidget);
      expect(find.text('Bu şehri aç'), findsOneWidget);
    });

    testWidgets('the card highlights the province it is about', (tester) async {
      await pumpPicker(tester);
      FakeMapSurface.tapFeature(const {'slug': 'mersin'});
      await tester.pumpAndSettle();

      final filter =
          FakeMapSurface.lastSpec!.layerFilters[provinceSelectedLayerId]!;
      expect(filter.last, 'mersin');
    });

    testWidgets('remembers the choice and lands in the city', (tester) async {
      final container = await pumpPicker(tester);
      FakeMapSurface.tapFeature(const {'slug': 'mersin'});
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bu şehri aç'));
      await tester.pumpAndSettle();

      expect(container.read(selectedCityControllerProvider), 'mersin');
      expect(find.byType(CityScreen), findsOneWidget);
    });

    testWidgets('opens the city framed by its own boundary, and caged to it', (
      tester,
    ) async {
      await pumpPicker(tester);
      FakeMapSurface.tapFeature(const {'slug': 'mersin'});
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bu şehri aç'));
      await tester.pumpAndSettle();

      final spec = FakeMapSurface.lastSpec!;
      // §2: the whole province in frame on arrival, and it cannot be
      // panned out of.
      expect(spec.initialCamera.zoom, greaterThan(5.5));
      expect(spec.cameraBounds!.contains(spec.initialCamera.target), isTrue);
      // The mask and the city's own edge are the last two layers, so
      // nothing can draw over the boundary that defines the screen.
      expect(spec.styleJson, contains('city-mask-fill'));
      expect(spec.styleJson, contains('city-edge-line'));
    });
  });

  group('layout', () {
    for (final (label, size) in [
      ('a small phone', const Size(320, 568)),
      ('a tall phone', const Size(412, 915)),
    ]) {
      for (final scale in [1.0, 1.3]) {
        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          testWidgets('$label holds the picker at ${scale}x in ${mode.name}', (
            tester,
          ) async {
            await pumpPicker(
              tester,
              size: size,
              textScale: scale,
              themeMode: mode,
            );
            expect(tester.takeException(), isNull);
          });

          testWidgets(
            '$label holds the longest province name at ${scale}x in '
            '${mode.name}',
            (tester) async {
              await pumpPicker(
                tester,
                size: size,
                textScale: scale,
                themeMode: mode,
              );
              // Afyonkarahisar and Kahramanmaraş are the two that overflow
              // a row first.
              await tester.enterText(find.byType(TextField), 'a');
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }

    testWidgets('lifts the search field above the keyboard', (tester) async {
      await pumpPicker(tester);
      final before = tester.getRect(find.byType(TextField));

      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      // The field is docked at the foot, so the keyboard has to push it up
      // rather than cover it — the one thing you are looking at while
      // typing cannot be the thing underneath the keys.
      final after = tester.getRect(find.byType(TextField));
      expect(after.top, lessThan(before.top));
      expect(after.bottom, lessThan(915 - 600));
      expect(tester.takeException(), isNull);
    });
  });
}

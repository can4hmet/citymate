import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/city/data/detailed_province_geometry.dart';
import 'package:citymate/features/city/data/province_outline.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/city/presentation/screens/city_screen.dart';
import 'package:citymate/features/city/presentation/widgets/province_glyph.dart';
import 'package:citymate/features/map/application/distance_unit.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:citymate/features/map/presentation/widgets/map_scale_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_surface.dart';
import '../../support/geo_fixtures.dart';

/// The city map screen — reached the moment a province is chosen.
///
/// The map itself is faked ([FakeMapSurface]); what belongs to this screen
/// is what is on top of and underneath it: the arrival scene that fills the
/// gap while the map is still loading, the rail that names the city and
/// leads back out of it, and what happens when either the basemap or the
/// province's own geometry cannot be found.
void main() {
  setUpAll(loadGeoFixtures);
  setUp(() => FakeMapSurface.lastSpec = null);

  Future<ProviderContainer> pumpCityScreen(
    WidgetTester tester, {
    String slug = 'mersin',
    Size size = const Size(412, 915),
    double textScale = 1.0,
    ThemeMode themeMode = ThemeMode.dark,
    bool reduceMotion = false,
    // Plain, nameable types rather than a pre-built `Override`: Riverpod
    // has renamed that type across major versions (see geoOverrides), and
    // a future the test controls itself is all any of these cases need.
    ProvinceAtlas? atlas,
    FutureOr<String>? basemap,
    FutureOr<Map<String, ProvinceOutline>>? outlines,
    FutureOr<Map<String, dynamic>>? geometry,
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
        provinceAtlasProvider.overrideWith((ref) => atlas ?? testProvinceAtlas),
        basemapSkeletonProvider.overrideWith(
          (ref) => basemap ?? testBasemapSkeleton,
        ),
        provinceOutlinesProvider.overrideWith(
          (ref) => outlines ?? testProvinceOutlines,
        ),
        detailedProvinceGeometryProvider.overrideWith(
          (ref, slug) => geometry ?? testDetailedGeometry[slug]!,
        ),
      ],
    );
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: AppRoutes.cityPath(slug),
      routes: [
        GoRoute(
          path: AppRoutes.city,
          builder: (context, state) => CityScreen(
            slug: state.pathParameters[AppRoutes.citySlugParam]!,
          ),
        ),
        GoRoute(
          path: AppRoutes.citySelect,
          builder: (context, state) => const Scaffold(body: Text('şehir seç')),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (context, state) => const Scaffold(body: Text('hesap')),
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
        ),
      ),
    );
    return container;
  }

  group('arrival scene', () {
    testWidgets(
      'shows the province silhouette and plate before the map is ready, '
      'not a blank frame',
      (tester) async {
        await pumpCityScreen(tester);
        // A single pump: the fake map's own postFrameCallback has been
        // scheduled but not yet applied, so this is the frame someone
        // actually arrives on.
        expect(find.byType(MapScaleBar), findsNothing);
        final mersin = testProvinceAtlas.bySlug('mersin')!;

        expect(find.byKey(const Key('city-arrival-scene')), findsOneWidget);
        expect(find.byType(ProvinceGlyph), findsOneWidget);
        expect(find.text(mersin.id), findsWidgets);
        expect(find.text(mersin.name), findsWidgets);

        final mapOpacity = tester.widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(FakeMapSurface),
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(mapOpacity.opacity, 0);

        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'reserves the silhouette slot empty until the outline resolves, '
      'without moving the name',
      (tester) async {
        final completer = Completer<Map<String, ProvinceOutline>>();
        await pumpCityScreen(
          tester,
          outlines: completer.future,
        );

        // Slot reserved — the plate and name are already at their final
        // position — but nothing is drawn into it yet.
        expect(find.byType(ProvinceGlyph), findsNothing);
        final nameBefore = tester.getRect(
          find
              .descendant(
                of: find.byKey(const Key('city-arrival-scene')),
                matching: find.text('Mersin'),
              )
              .first,
        );

        completer.complete(testProvinceOutlines);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));

        expect(find.byType(ProvinceGlyph), findsOneWidget);
        final nameAfter = tester.getRect(
          find
              .descendant(
                of: find.byKey(const Key('city-arrival-scene')),
                matching: find.text('Mersin'),
              )
              .first,
        );
        expect(nameAfter, nameBefore);

        await tester.pumpAndSettle();
      },
    );
  });

  group('rail', () {
    testWidgets('carries the map-pinned glyph and not the old pair', (
      tester,
    ) async {
      await pumpCityScreen(tester);
      await tester.pumpAndSettle();

      final rail = find.byKey(const Key('city-rail'));
      expect(
        find.descendant(of: rail, matching: find.byIcon(AppIcons.changeCity)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rail, matching: find.byIcon(AppIcons.viewList)),
        findsNothing,
      );
      expect(
        find.descendant(of: rail, matching: find.byIcon(AppIcons.exploreCity)),
        findsNothing,
      );
    });

    testWidgets('labels the change-city control for assistive tech', (
      tester,
    ) async {
      await pumpCityScreen(tester);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Şehir değiştir'), findsOneWidget);
    });

    testWidgets('sets the province name in the heading family, not a label', (
      tester,
    ) async {
      await pumpCityScreen(tester);
      await tester.pumpAndSettle();

      final nameText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('city-rail')),
          matching: find.text('Mersin'),
        ),
      );
      expect(nameText.style?.fontFamily, AppFontFamily.balooTwo);
    });

    testWidgets('fires a haptic and returns to the picker on tap', (
      tester,
    ) async {
      await pumpCityScreen(tester);
      await tester.pumpAndSettle();

      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Şehir değiştir'));
      await tester.pumpAndSettle();

      expect(
        calls.any(
          (call) =>
              call.method == 'HapticFeedback.vibrate' &&
              call.arguments == 'HapticFeedbackType.selectionClick',
        ),
        isTrue,
        reason: 'expected a selectionClick haptic among $calls',
      );
      expect(find.text('şehir seç'), findsOneWidget);
    });
  });

  group('error states', () {
    testWidgets(
      'shows a real error instead of a blank frame when the basemap fails '
      'to load',
      (tester) async {
        await pumpCityScreen(
          tester,
          // A `StateError`, not an `Exception`: Riverpod 3's default retry
          // policy (ProviderContainer.defaultRetry) skips anything that is
          // an `Error`, which is also what a genuinely missing or corrupt
          // bundled asset actually throws (`FlutterError extends Error`) —
          // so this matches production failure shape, not just test
          // convenience. `.ignore()` tells the zone this error is handled
          // deliberately (by the FutureProvider that consumes it a tick
          // later) rather than a leaked, unawaited failure.
          basemap: Future<String>.error(
            StateError('disk read failed'),
          )..ignore(),
        );
        await tester.pumpAndSettle();

        expect(find.text('Harita açılamadı'), findsOneWidget);
        expect(find.byType(FakeMapSurface), findsNothing);
      },
    );

    testWidgets(
      'shows the same error, not a blank frame, when the province has no '
      'detailed geometry file to load',
      (tester) async {
        // The atlas still lists the province — `bySlug` succeeds — but its
        // own `assets/geo/cities/<slug>.geojson` cannot be read. A
        // data-integrity bug (a slug the picker knows that the generator
        // never wrote a file for) rather than a network hiccup, but this
        // screen cannot tell the two apart and should not try to.
        await pumpCityScreen(
          tester,
          geometry: Future<Map<String, dynamic>>.error(
            StateError('no detailed geometry for this province'),
          )..ignore(),
        );
        await tester.pumpAndSettle();

        expect(find.text('Harita açılamadı'), findsOneWidget);
        expect(find.byType(FakeMapSurface), findsNothing);
      },
    );

    testWidgets('leaving the error state returns to the picker', (
      tester,
    ) async {
      await pumpCityScreen(
        tester,
        basemap: Future<String>.error(StateError('disk read failed'))..ignore(),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Şehir seçin'));
      await tester.pumpAndSettle();

      expect(find.text('şehir seç'), findsOneWidget);
    });
  });

  group('layout', () {
    for (final slug in ['kahramanmaras', 'afyonkarahisar']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'holds $slug on a small phone at 1.3x in ${mode.name}',
          (tester) async {
            await pumpCityScreen(
              tester,
              slug: slug,
              size: const Size(320, 568),
              textScale: 1.3,
              themeMode: mode,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    /// Renders the arrival scene's own name [Text] (not the rail's copy,
    /// which stays mounted alongside it once the map loads) and returns its
    /// height — the thing a whole-row `FittedBox` used to be able to shrink
    /// *below* its unscaled size even as `textScale` went up, which
    /// `tester.takeException()` above would never catch.
    Future<double> arrivalNameHeight(
      WidgetTester tester, {
      required String slug,
      required ProvinceAtlas atlas,
      required String name,
      required double textScale,
    }) async {
      // Tears down whatever tree an earlier call in this same test left
      // mounted before mounting the next one. `pumpCityScreen` builds a
      // fresh `ProviderContainer` every call; leaving a previous one's
      // tree attached while `pumpWidget` diffs a second one in over it
      // (both are `MaterialApp.router`, so the framework reuses elements
      // instead of unmounting) races `detailedProvinceGeometryProvider`'s
      // `autoDispose` disposal timer against that reuse. A widget of an
      // unrelated type in between forces a real unmount first.
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpCityScreen(
        tester,
        slug: slug,
        atlas: atlas,
        size: const Size(320, 568),
        textScale: textScale,
      );
      await tester.pumpAndSettle();
      final nameFinder = find
          .descendant(
            of: find.byKey(const Key('city-arrival-scene')),
            matching: find.text(name),
          )
          .first;
      return tester.getSize(nameFinder).height;
    }

    testWidgets(
      'grows the arrival name text height with textScale for a short name '
      'that never triggers overflow handling (Mersin)',
      (tester) async {
        final mersin = testProvinceAtlas.bySlug('mersin')!;
        final unscaled = await arrivalNameHeight(
          tester,
          slug: 'mersin',
          atlas: testProvinceAtlas,
          name: mersin.name,
          textScale: 1,
        );
        final scaled = await arrivalNameHeight(
          tester,
          slug: 'mersin',
          atlas: testProvinceAtlas,
          name: mersin.name,
          textScale: 1.3,
        );
        expect(
          scaled,
          greaterThanOrEqualTo(unscaled),
          reason:
              'text-scale must never shrink the arrival name, short or long',
        );
      },
    );

    testWidgets(
      'grows the arrival name text height with textScale for a long name '
      'that triggers the overflow handling (Kahramanmaraş)',
      (tester) async {
        const slug = 'kahramanmaras';
        final atlas = testProvinceAtlas;
        final province = atlas.bySlug(slug)!;
        final unscaled = await arrivalNameHeight(
          tester,
          slug: slug,
          atlas: atlas,
          name: province.name,
          textScale: 1,
        );
        final scaled = await arrivalNameHeight(
          tester,
          slug: slug,
          atlas: atlas,
          name: province.name,
          textScale: 1.3,
        );
        expect(
          scaled,
          greaterThanOrEqualTo(unscaled),
          reason:
              'a whole-row FittedBox used to shrink this name as textScale '
              'went up instead of growing it — the exact regression this '
              'test guards against',
        );
      },
    );
  });

  testWidgets('scale tracks the camera and unit without rebuilding the map', (
    tester,
  ) async {
    final scope = await pumpCityScreen(tester, slug: 'kahramanmaras');
    await tester.pumpAndSettle();
    final surface = FakeMapSurface.lastSpec!;
    final bar = find.byType(MapScaleBar);
    expect(tester.widget<MapScaleBar>(bar).camera, surface.initialCamera);
    expect(
      find.descendant(of: bar, matching: find.textContaining('km')),
      findsOneWidget,
    );

    const close = CameraPosition(target: LatLng(37.58, 36.93), zoom: 16);
    surface.onCameraMove!(close);
    await tester.pump();
    expect(tester.widget<MapScaleBar>(bar).camera, close);
    expect(
      find.descendant(of: bar, matching: find.textContaining(' m')),
      findsOneWidget,
    );
    expect(FakeMapSurface.lastSpec, same(surface));

    expect(
      await scope.read(distanceUnitProvider.notifier).save(DistanceUnit.mi),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: bar, matching: find.textContaining('ft')),
      findsOneWidget,
    );
    expect(tester.widget<MapScaleBar>(bar).camera, close);
    expect(FakeMapSurface.lastSpec, same(surface));

    await tester.pumpWidget(const SizedBox.shrink());
    surface.onCameraMove!(surface.initialCamera);
    expect(tester.takeException(), isNull);
  });

  group('camera zoom range', () {
    testWidgets(
      'clamps minZoom to a small tolerance below the real arrival zoom, '
      'not a hardcoded constant, and maxZoom to 18',
      (tester) async {
        await pumpCityScreen(tester);
        final spec = FakeMapSurface.lastSpec!;
        final province = testProvinceAtlas.bySlug('mersin')!;
        final arrivalZoom = zoomToFit(
          province.bounds,
          const Size(412, 915),
        );

        // The camera actually opened at the zoom this test independently
        // recomputes — otherwise a passing minZoom/maxZoom assertion below
        // would prove nothing about where they sit relative to arrival.
        expect(spec.initialCamera.zoom, arrivalZoom);
        expect(spec.minZoom, closeTo(arrivalZoom - 0.15, 1e-9));
        expect(spec.maxZoom, 18);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'moves minZoom with the arrival zoom when the screen size changes, '
      'proving it is derived rather than a fixed number',
      (tester) async {
        await pumpCityScreen(tester, size: const Size(320, 568));
        final spec = FakeMapSurface.lastSpec!;
        final province = testProvinceAtlas.bySlug('mersin')!;
        final arrivalZoom = zoomToFit(
          province.bounds,
          const Size(320, 568),
        );

        expect(spec.minZoom, closeTo(arrivalZoom - 0.15, 1e-9));
        expect(spec.maxZoom, 18);
        await tester.pumpAndSettle();
      },
    );
  });

  group('reduced motion', () {
    testWidgets('runs an entrance animation when motion is not reduced', (
      tester,
    ) async {
      await pumpCityScreen(tester);
      // flutter_animate starts its controller from a post-frame callback,
      // not synchronously during build, so the ticker only shows up on the
      // frame after the first.
      await tester.pump();
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'collapses straight to the final frame when the system reduces motion',
      (tester) async {
        await pumpCityScreen(tester, reduceMotion: true);
        await tester.pump();
        expect(tester.binding.transientCallbackCount, 0);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('city-arrival-scene')), findsOneWidget);
      },
    );

    testWidgets(
      'collapses straight to the final frame under AmbientMotion.debugStill',
      (tester) async {
        AmbientMotion.debugStill = true;
        addTearDown(() => AmbientMotion.debugStill = false);
        await pumpCityScreen(tester);
        await tester.pump();
        expect(tester.binding.transientCallbackCount, 0);
        await tester.pumpAndSettle();
      },
    );
  });
}

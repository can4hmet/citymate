import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/city/application/selected_city_controller.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/screens/city_canvas_screen.dart';
import 'package:citymate/features/city/presentation/screens/city_screen.dart';
import 'package:citymate/features/city/presentation/widgets/province_canvas.dart';
import 'package:citymate/features/city/presentation/widgets/province_glyph.dart';
import 'package:citymate/features/city/presentation/widgets/province_list_view.dart';
import 'package:citymate/features/city/presentation/widgets/province_result_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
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
  // The picker's sheet lights itself for three minutes and its opening
  // descent runs for a second and a half; neither is something a
  // `pumpAndSettle` can wait out. Held still for the suite; see
  // AmbientMotion.debugStill.
  AmbientMotion.debugStill = true;

  setUpAll(loadGeoFixtures);
  setUp(() => FakeMapSurface.lastSpec = null);

  /// Drives a tap on a province, as if someone had hit that shape.
  ///
  /// The canvas hit-tests its own paths now, and aiming a synthetic tap at
  /// one of eighty-one polygons would be a test of arithmetic that
  /// `province_shapes_test.dart` already holds. What this screen owes is
  /// *what it does* about a tap.
  void tapProvince(WidgetTester tester, String slug) {
    final canvas = tester.widget<ProvinceCanvas>(find.byType(ProvinceCanvas));
    canvas.onProvinceTapped(testProvinceAtlas.bySlug(slug)!);
  }

  Province? selectionOn(WidgetTester tester) =>
      tester.widget<ProvinceCanvas>(find.byType(ProvinceCanvas)).selected;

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
          path: AppRoutes.settings,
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

    testWidgets('draws the country itself rather than a hole', (
      tester,
    ) async {
      await pumpPicker(tester);
      expect(find.byType(ProvinceCanvas), findsOneWidget);
      // Nothing on this screen is a platform view any more, so nothing on
      // it can be a rectangle that renders in production and nowhere else.
      expect(FakeMapSurface.lastSpec, isNull);
    });

    testWidgets('does not caption the map with a count of it', (tester) async {
      await pumpPicker(tester);
      // "81 il" told a first-time user nothing they could act on and sat
      // between the title and the way into settings, which are the two
      // things on the rail that do.
      expect(find.text('81 il'), findsNothing);
    });

    testWidgets('draws no selection until there is one', (tester) async {
      await pumpPicker(tester);
      expect(selectionOn(tester), isNull);
    });
  });

  group('searching', () {
    testWidgets('reduced motion shows and clears results without animating '
        'the dock size', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpPicker(tester);

      await tester.enterText(find.byType(TextField), 'mersin');
      await tester.pump();
      expect(find.text('Mersin', findRichText: true), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Aramayı temizle'));
      await tester.pump();
      expect(find.text('Mersin', findRichText: true), findsNothing);
    });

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

    testWidgets('a tap on a row goes straight into the city, not a '
        'card', (tester) async {
      // Phase A3: `_handleRowTap` navigates unconditionally now, per the
      // class doc's "a tap on a row goes straight in" rule — there is no
      // longer a closed branch to take instead.
      final container = await pumpPicker(tester);
      await tester.enterText(find.byType(TextField), 'yalova');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ResultRow));
      await tester.pumpAndSettle();

      expect(container.read(selectedCityControllerProvider), 'yalova');
      expect(find.byType(CityScreen), findsOneWidget);
    });
  });

  group('choosing a city', () {
    testWidgets('a tap on the map opens a card rather than jumping', (
      tester,
    ) async {
      await pumpPicker(tester);
      tapProvince(tester, 'mersin');
      await tester.pumpAndSettle();

      expect(find.text('Mersin'), findsOneWidget);
      expect(find.text('Bu şehri aç'), findsOneWidget);
    });

    testWidgets('puts the card in the same place wherever the tap landed', (
      tester,
    ) async {
      // The card used to jump to the top of the screen when the tapped
      // province sat low, so the answer to a tap appeared in one of two
      // places depending on where you tapped. It is at the foot, always.
      await pumpPicker(tester);
      tapProvince(tester, 'mersin');
      await tester.pumpAndSettle();

      final card = tester.getRect(find.text('Bu şehri aç'));
      expect(card.top, greaterThan(915 / 2));
    });

    testWidgets('the card highlights the province it is about', (tester) async {
      await pumpPicker(tester);
      tapProvince(tester, 'mersin');
      await tester.pumpAndSettle();

      expect(selectionOn(tester)?.slug, 'mersin');
    });

    testWidgets('remembers the choice and lands in the city', (tester) async {
      final container = await pumpPicker(tester);
      tapProvince(tester, 'mersin');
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
      tapProvince(tester, 'mersin');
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

  group('province status is no longer shown (Phase A2)', () {
    // All 81 provinces answer the same way when tapped (Phase A1), so the
    // open/closed UI this group used to exercise has nothing left to say —
    // it was removed rather than left to render identically on every row.
    // See the ui-agent brief for D1 (`_Selection`) and D2 (`PlateBadge`).

    testWidgets(
      'plate badges are drawn in one quiet colour, never a status colour',
      (tester) async {
        await pumpPicker(tester);
        await tester.tap(find.bySemanticsLabel('Liste görünümüne geç'));
        await tester.pumpAndSettle();

        final badge = find.byType(PlateBadge).first;
        final colors = tester.element(badge).colors;

        final fill =
            tester
                    .widget<Container>(
                      find.descendant(
                        of: badge,
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration;
        expect(fill.color, colors.surfaceMuted);

        final label = tester.widget<Text>(
          find.descendant(of: badge, matching: find.byType(Text)),
        );
        expect(label.style?.color, colors.textPrimary);
      },
    );

    // `find.bySemanticsLabel` reads the *merged* accessibility tree, which
    // also folds in the plate-code and name `Text` children beneath the
    // row's own `Semantics` — a pre-existing merge this phase does not
    // touch. What this phase changed is the row's own `label:` argument, so
    // these check that property directly, on the `Semantics` widget itself.
    bool hasExactLabel(Widget widget, String label) =>
        widget is Semantics && widget.properties.label == label;

    bool hasLabelContaining(Widget widget, String needle) =>
        widget is Semantics &&
        (widget.properties.label?.toLowerCase().contains(needle) ?? false);

    testWidgets(
      'a list row is labelled with the province name alone, not an '
      'open/closed status',
      (tester) async {
        await pumpPicker(tester);
        await tester.tap(find.bySemanticsLabel('Liste görünümüne geç'));
        await tester.pumpAndSettle();

        final list = find.byType(ProvinceListView);
        expect(
          find.descendant(
            of: list,
            matching: find.byWidgetPredicate((w) => hasExactLabel(w, 'Adana')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: list,
            matching: find.byWidgetPredicate(
              (w) => hasLabelContaining(w, 'açık'),
            ),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'a search result row is labelled with the province name alone',
      (tester) async {
        await pumpPicker(tester);
        await tester.enterText(find.byType(TextField), 'adana');
        await tester.pumpAndSettle();

        final results = find.byType(ProvinceResultList);
        expect(
          find.descendant(
            of: results,
            matching: find.byWidgetPredicate((w) => hasExactLabel(w, 'Adana')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: results,
            matching: find.byWidgetPredicate(
              (w) => hasLabelContaining(w, 'açık'),
            ),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'the selection card carries no separate status chip or description '
      'sentence',
      (tester) async {
        await pumpPicker(tester);
        tapProvince(tester, 'mersin');
        await tester.pumpAndSettle();

        expect(find.text('Açık'), findsNothing);
        expect(find.text('Yakında'), findsNothing);
        expect(find.textContaining('İşletmeler, ulaşım'), findsNothing);
      },
    );

    testWidgets(
      'the selection card draws its province glyph larger, always in '
      'brand colour, flush with the header row',
      (tester) async {
        await pumpPicker(tester);
        tapProvince(tester, 'mersin');
        await tester.pumpAndSettle();

        final glyph = tester.widget<ProvinceGlyph>(
          find.byType(ProvinceGlyph),
        );
        expect(glyph.size, 60);
        expect(
          glyph.colour,
          tester.element(find.byType(ProvinceGlyph)).colors.brand,
        );

        // Left-aligned under the plate numeral, not centred under it — the
        // glyph is a direct Column child now, not wrapped in its own Row.
        final idRect = tester.getRect(find.text('33'));
        final glyphRect = tester.getRect(find.byType(ProvinceGlyph));
        expect(glyphRect.left, closeTo(idRect.left, 0.5));
      },
    );
  });

  group('touch cancels a gliding map', () {
    testWidgets(
      'a pointer landing on the canvas stops a fling before it decides a '
      'tap',
      (tester) async {
        await pumpPicker(tester);
        final baseline = tester.binding.transientCallbackCount;

        // A throw hands the camera to a ballistic simulation, which keeps
        // ticking on its own until it either settles or is told to stop.
        await tester.fling(
          find.byType(ProvinceCanvas),
          const Offset(-300, 0),
          1000,
        );
        await tester.pump();
        expect(
          tester.binding.transientCallbackCount,
          greaterThan(baseline),
          reason: 'the fling should still be gliding',
        );

        // A bare touch — down, no move — must not wait for a drag to be
        // recognised before it cancels the glide, or a tap on a still-moving
        // map hit-tests the wrong frame.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(ProvinceCanvas)),
        );
        await tester.pump();
        expect(
          tester.binding.transientCallbackCount,
          baseline,
          reason: 'a bare pointer-down should have stopped the glide',
        );

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
  });

  group('dismissing a selection', () {
    testWidgets(
      'collapses the card before the search pill returns, not together',
      (tester) async {
        await pumpPicker(tester);
        tapProvince(tester, 'mersin');
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);

        await tester.tap(find.bySemanticsLabel('Kapat'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // The card is still on its way out...
        expect(find.text('Mersin'), findsOneWidget);
        // ...and the controls have not started to grow back — the two
        // never move in the same frame.
        expect(find.byType(SizeTransition), findsOneWidget);
        expect(tester.getSize(find.byType(SizeTransition)).height, 0);

        await tester.pumpAndSettle();
        expect(find.text('Mersin'), findsNothing);
        expect(
          tester.getSize(find.byType(SizeTransition)).height,
          greaterThan(0),
        );
      },
    );

    testWidgets(
      'the outgoing card keeps fading out even when a different province '
      'is picked before it finishes',
      (tester) async {
        // A card mid-exit must never be handed back to a later, unrelated
        // selection's animation — it has to keep counting down on its own.
        await pumpPicker(tester);
        tapProvince(tester, 'mersin');
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Kapat'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        double opacityOfCardShowing(String text) {
          final finder = find
              .ancestor(
                of: find.text(text),
                matching: find.byType(FadeTransition),
              )
              .first;
          return tester.widget<FadeTransition>(finder).opacity.value;
        }

        final beforeReselect = opacityOfCardShowing('Mersin');

        // A different province, chosen while Mersin's card is still on its
        // way out.
        tapProvince(tester, 'adana');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));

        final afterReselect = opacityOfCardShowing('Mersin');
        expect(
          afterReselect,
          lessThanOrEqualTo(beforeReselect),
          reason:
              "Mersin's card is exiting on its own timeline; picking a "
              'different province must not brighten it back up.',
        );
      },
    );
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

    testWidgets('large device and app text still allow map, list and search', (
      tester,
    ) async {
      await pumpPicker(tester, size: const Size(320, 640), textScale: 2.16);
      await tester.tap(find.bySemanticsLabel('Liste görünümüne geç'));
      await tester.pumpAndSettle();
      expect(find.text('Adana'), findsOneWidget);
      final longName = find.text('Afyonkarahisar');
      expect(
        tester.renderObject<RenderParagraph>(longName).didExceedMaxLines,
        isFalse,
      );
      final last = find.bySemanticsLabel('Z harfine git');
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(find.text('Zonguldak').hitTestable(), findsOneWidget);
      final letter = find.bySemanticsLabel('M harfine git');
      await tester.ensureVisible(letter);
      await tester.pumpAndSettle();
      expect(tester.getSize(letter).shortestSide, greaterThanOrEqualTo(44));
      await tester.tap(letter);
      await tester.pumpAndSettle();
      expect(find.text('Manisa'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Harita görünümüne geç'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'afyon');
      await tester.pumpAndSettle();
      expect(find.text('Afyonkarahisar'), findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(longName).didExceedMaxLines,
        isFalse,
      );
      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Eşleşme yok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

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

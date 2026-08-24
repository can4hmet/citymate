import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_surface.dart';
import '../../support/geo_fixtures.dart';

Future<Widget> _pumpableApp() async {
  // Pre-onboarded: these tests exercise post-onboarding behaviour.
  // The onboarding flow itself has its own dedicated test file.
  SharedPreferences.setMockInitialValues({'onboarding_completed': true});
  final prefs = await SharedPreferences.getInstance();

  // The guard holds every route on the splash screen until the session
  // question is answered, so these tests have to answer it before they can
  // see anything else — the same order a real cold start goes through.
  final auth = FakeAuthRepository();
  await auth.resolveStoredSession();

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(auth),
      fakeMapSurface,
      ...geoOverrides,
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          theme: AppTheme.dark(),
          routerConfig: router,
        );
      },
    ),
  );
}

/// The showcase moved off the home route (CLAUDE.md: a component gallery
/// must never be reachable by a real user) to a dev-only path that only
/// exists under kDebugMode — true for `flutter test`, so it is reachable
/// here the same way a developer would reach it: by going there directly,
/// never by following an in-app link.
Future<void> _openDebugShowcase(WidgetTester tester) async {
  final context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).go(AppRoutes.debugShowcase);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadGeoFixtures);

  // The auth screens carry two endless ambient animations — the core
  // inside the card's parked edge light, and the point travelling
  // around each control's ring — and pumpAndSettle cannot settle
  // either. Held still for the suite; see AmbientMotion.debugStill.
  AmbientMotion.debugStill = true;

  Future<void> useTallSurface(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('home route shows all eight showcase category cards', (
    tester,
  ) async {
    await useTallSurface(tester);
    await tester.pumpWidget(await _pumpableApp());
    await tester.pumpAndSettle();
    await _openDebugShowcase(tester);

    // Every section appears in the index; the four shortcut sections also
    // appear in the quick-access rail above it, so those show up twice.
    for (final title in [
      'Renkler',
      'Tipografi',
      'Butonlar',
      'Kartlar & Çipler',
      'Girdiler',
      'Yükleme & Boş Durumlar',
      'Alt Paneller',
      'İkonlar',
      'Cam Yüzeyler',
    ]) {
      expect(find.text(title), findsWidgets, reason: '$title is missing');
    }
  });

  testWidgets('tapping a category card navigates to its detail screen', (
    tester,
  ) async {
    await useTallSurface(tester);
    await tester.pumpWidget(await _pumpableApp());
    await tester.pumpAndSettle();
    await _openDebugShowcase(tester);

    await tester.tap(find.text('Renkler').last);
    await tester.pumpAndSettle();

    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Renkler'), findsWidgets);
  });

  testWidgets('back button returns to the showcase home screen', (
    tester,
  ) async {
    await useTallSurface(tester);
    await tester.pumpWidget(await _pumpableApp());
    await tester.pumpAndSettle();
    await _openDebugShowcase(tester);

    await tester.tap(find.text('Tipografi').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Butonlar'), findsWidgets);
  });
}

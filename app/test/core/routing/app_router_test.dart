import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _pumpableApp() async {
  SharedPreferences.setMockInitialValues({});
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

void main() {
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

    await tester.tap(find.text('Tipografi').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Butonlar'), findsWidgets);
  });
}

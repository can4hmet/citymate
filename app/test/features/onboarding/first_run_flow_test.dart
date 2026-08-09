import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// End-to-end over the real router: a fresh install has no
/// `onboarding_completed` flag, so the very first frame it can land on is
/// the first-run flow, and every one of its three exits (sign in, sign up,
/// continue as guest) has to actually get the user where they chose to go
/// — and mark the flag, so the flow does not reappear.
void main() {
  Future<SharedPreferences> pumpFreshInstall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // No 'onboarding_completed' key at all: exactly what SharedPreferences
    // looks like on a device that has never run the app.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final auth = FakeAuthRepository();
    await auth.resolveStoredSession();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            routerConfig: ref.watch(appRouterProvider),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return prefs;
  }

  testWidgets('a fresh install opens on the first-run flow, not home', (
    tester,
  ) async {
    await pumpFreshInstall(tester);

    expect(find.text('Şehrini keşfet'), findsOneWidget);
  });

  testWidgets('Devam et walks through all three intro slides in order', (
    tester,
  ) async {
    await pumpFreshInstall(tester);

    expect(find.text('Şehrini keşfet'), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Devam et'));
    await tester.pumpAndSettle();
    expect(find.text('Nasıl gideceğini bil'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, 'Devam et'));
    await tester.pumpAndSettle();
    expect(find.text('İnternetsiz de yanında'), findsOneWidget);
  });

  testWidgets('Atla skips straight past the permission pages to the choice '
      'page', (tester) async {
    await pumpFreshInstall(tester);

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    expect(find.text('Başlayalım'), findsOneWidget);
    // No skip control on the last page — there is nothing left to skip to.
    expect(find.text('Atla'), findsNothing);
  });

  testWidgets("declining a permission with 'Şimdi değil' still advances the "
      'flow — denial cannot dead-end it', (tester) async {
    await pumpFreshInstall(tester);

    // Two intro slides in, one permission page away.
    await tester.tap(find.widgetWithText(AppButton, 'Devam et'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Devam et'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Devam et'));
    await tester.pumpAndSettle();

    expect(find.text('Randevunu unutma'), findsOneWidget);
    await tester.tap(find.text('Şimdi değil'));
    await tester.pumpAndSettle();
    expect(find.text('Sana en yakınını bul'), findsOneWidget);
    await tester.tap(find.text('Şimdi değil'));
    await tester.pumpAndSettle();

    expect(find.text('Başlayalım'), findsOneWidget);
  });

  testWidgets('continuing as a guest marks onboarding complete and reaches '
      'home', (tester) async {
    final prefs = await pumpFreshInstall(tester);
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Misafir olarak devam et'));
    await tester.pumpAndSettle();

    expect(find.text('Başlayalım'), findsNothing);
    expect(prefs.getBool('onboarding_completed'), isTrue);
  });

  testWidgets('choosing sign-up from the flow reaches the real sign-up '
      'screen, and the flow does not return on its own', (tester) async {
    final prefs = await pumpFreshInstall(tester);
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hesap oluştur'));
    await tester.pumpAndSettle();

    expect(find.text('Şehri sana göre kur'), findsOneWidget);
    expect(prefs.getBool('onboarding_completed'), isTrue);
  });

  testWidgets('a returning guest — flag already set — never sees the flow '
      'again', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository();
    await auth.resolveStoredSession();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            routerConfig: ref.watch(appRouterProvider),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Şehrini keşfet'), findsNothing);
  });
}

import 'package:citymate/app.dart';
import 'package:citymate/core/auth/app_lock_gate.dart';
import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/contrast_controller.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/auth_backdrop.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'device and manual contrast preserve theme, routes and overlays, dark $dark',
      (t) async {
        SharedPreferences.setMockInitialValues({
          'theme_mode': dark ? 'dark' : 'light',
          'text_size': 'large',
          'map_view': 'satellite',
        });
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) =>
                  const PreferencePage(section: Preference.accessibility),
            ),
            GoRoute(
              path: '/editor',
              builder: (_, _) => const Scaffold(
                body: AuthBackdrop(child: AppGlassSurface(child: TextField())),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appRouterProvider.overrideWithValue(router),
          ],
        );
        addTearDown(container.dispose);
        void system({required bool enabled}) {
          t.platformDispatcher.accessibilityFeaturesTestValue =
              FakeAccessibilityFeatures(
                highContrast: enabled,
                disableAnimations: true,
              );
        }

        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
        system(enabled: false);
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const CityMateApp(),
          ),
        );
        await t.pumpAndSettle();
        final gate = find.byType(AppLockGate);
        final gateState = t.state(gate);
        final label = find.text('Yüksek kontrast');
        void check({required bool enhanced}) {
          final context = t.element(gate);
          expect(context.colors.highContrast, enhanced);
          expect(
            Theme.of(context).brightness,
            dark ? Brightness.dark : Brightness.light,
          );
          expect(t.state(gate), same(gateState));
          expect(
            MediaQuery.textScalerOf(context).scale(16),
            closeTo(17.6, .001),
          );
        }

        check(enhanced: false);
        expect(find.text('YAKINDA'), findsNothing);
        await t.tap(label);
        await t.pumpAndSettle();
        check(enhanced: true);
        expect(prefs.getString('contrast_mode'), 'enhanced');
        system(enabled: true);
        await t.pumpAndSettle();
        expect(find.byType(Switch), findsNothing);
        system(enabled: false);
        await t.pumpAndSettle();
        check(enhanced: true);
        await t.tap(label);
        await t.pumpAndSettle();
        check(enhanced: false);
        router.go('/editor');
        await t.pumpAndSettle();
        final field = find.byType(TextField);
        await t.enterText(field, 'Mersin');
        final editor = t.state(field);
        final dialog = showDialog<void>(
          context: t.element(field),
          builder: (_) =>
              const Dialog(child: AppGlassSurface(child: Text('Detay'))),
        );
        await t.pumpAndSettle();
        final glass = find.widgetWithText(AppGlassSurface, 'Detay');
        final blur = find.descendant(
          of: glass,
          matching: find.byWidgetPredicate(
            (w) => w is BackdropFilter && w.enabled,
          ),
        );
        expect(blur, findsOneWidget);
        system(enabled: true);
        await t.pumpAndSettle();
        check(enhanced: true);
        expect(t.element(glass).colors.highContrast, isTrue);
        expect(blur, findsNothing);
        expect(container.read(contrastModeProvider), ContrastMode.system);
        expect(prefs.getString('map_view'), 'satellite');
        system(enabled: false);
        await t.pumpAndSettle();
        check(enhanced: false);
        expect(blur, findsOneWidget);
        Navigator.pop(t.element(glass));
        await t.pumpAndSettle();
        await dialog;
        expect(t.state(field), same(editor));
        expect(find.text('Mersin'), findsOneWidget);
      },
    );
  }
}

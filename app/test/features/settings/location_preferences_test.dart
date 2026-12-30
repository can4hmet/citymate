import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/application/location_controller.dart';
import 'package:citymate/features/settings/presentation/screens/location_preferences.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Guest extends AuthController {
  @override
  AuthState build() => const AuthState.guest();
}

class _Location extends LocationController {
  _Location(this.initial);
  final LocationState initial;
  final changes = <bool>[];
  int checks = 0;
  int requests = 0;
  int settings = 0;

  @override
  LocationState build() => initial;

  void emit(LocationState next) {
    if (!identical(state, next)) state = next;
  }

  @override
  Future<void> refresh() async => checks++;

  @override
  Future<void> setEnabled({required bool value}) async => changes.add(value);

  @override
  Future<void> requestPermission() async => requests++;

  @override
  Future<void> openSettings() async => settings++;
}

void main() {
  late _Location location;
  final control = find.byType(Switch);
  final title = find.text('Haritada konumumu göster');
  final grant = find.text('İzin ver');
  final settings = find.text('Uygulama ayarlarını aç');
  final refresh = find.byTooltip('Konum durumunu yenile');
  const ready = LocationState(
    enabled: true,
    serviceEnabled: true,
    access: LocationAccess.granted,
  );

  Future<void> tap(WidgetTester tester, Finder target) async {
    if (target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
    }
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester,
    LocationState state, {
    Preference? section,
    bool small = false,
  }) async {
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    location = _Location(state);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(_Guest.new),
          locationControllerProvider.overrideWith(() => location),
        ],
        child: MaterialApp(
          theme: small ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 1.8 : 1),
              disableAnimations: small,
            ),
            child: child!,
          ),
          home: section == null
              ? const LocationPreferencesPage()
              : PreferencePage(section: section),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('distance selection never requests or enables location', (
    tester,
  ) async {
    await show(tester, ready, section: Preference.location);
    await tap(tester, find.text('Mil (mi)'));
    expect(
      (await SharedPreferences.getInstance()).getString('distance_unit'),
      'mi',
    );
    expect(location.requests, 0);
    expect(location.checks, 0);
    expect(location.changes, isEmpty);
  });

  for (final section in [Preference.privacy, Preference.location]) {
    testWidgets('opens the same preferences from ${section.name} and returns', (
      tester,
    ) async {
      await show(
        tester,
        ready,
        section: section,
        small: section == Preference.privacy,
      );
      expect(title, findsNothing);
      await tap(
        tester,
        find.text(
          section == Preference.privacy ? 'Konum tercihleri' : 'Konum izni',
        ),
      );
      expect(find.byType(LocationPreferencesPage), findsOneWidget);
      expect(title, findsOneWidget);
      expect(control, findsOneWidget);
      expect(location.requests, 0);
      expect(location.changes, isEmpty);
      await tap(tester, find.byTooltip('Geri'));
      expect(find.text(section.title), findsOneWidget);
      expect(find.byType(LocationPreferencesPage), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'account preference describes privacy and leaves granted access alone',
    (tester) async {
      await show(tester, ready);
      final emblem = tester.widget<SettingsCategoryIcon>(
        find.byType(SettingsCategoryIcon),
      );
      expect(emblem.icon, AppIcons.location);
      expect(emblem.tint, AppColors.settingsGreen);
      expect(find.textContaining('hesabında'), findsOneWidget);
      expect(find.textContaining('yaklaşık veya hassas'), findsOneWidget);
      expect(find.textContaining('Konum geçmişi tutulmaz'), findsOneWidget);
      expect(find.textContaining('hesabına gönderilmez'), findsOneWidget);
      expect(find.text('İzin verildi'), findsOneWidget);
      expect(grant, findsNothing);
      expect(settings, findsNothing);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await tap(tester, title);
      expect(location.changes, [false]);
      expect(location.requests, 0);
      expect(location.settings, 0);
      expect(tester.widget<Switch>(control).value, isTrue);
    },
  );

  testWidgets(
    'guest change and permission request are independent explicit actions',
    (tester) async {
      await show(
        tester,
        const LocationState(
          guest: true,
          enabled: false,
          serviceEnabled: true,
          access: LocationAccess.denied,
        ),
      );
      expect(find.textContaining('bu cihazda'), findsOneWidget);
      expect(find.text('İzin verilmedi'), findsOneWidget);
      await tap(tester, control);
      expect(location.changes, [true]);
      expect(location.requests, 0);
      location.emit(
        const LocationState(
          guest: true,
          enabled: true,
          serviceEnabled: true,
          access: LocationAccess.denied,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('konumun gösterilemiyor'), findsOneWidget);
      await tap(tester, grant);
      expect(location.requests, 1);
      expect(location.changes, [true]);
      expect(location.settings, 0);
    },
  );

  testWidgets(
    'blocked permission and disabled service explain what to do in large dark layout',
    (tester) async {
      await show(
        tester,
        const LocationState(
          enabled: true,
          serviceEnabled: false,
          access: LocationAccess.blocked,
        ),
        small: true,
      );
      expect(find.textContaining('konumun gösterilemiyor'), findsOneWidget);
      expect(find.textContaining('Ayarlar > Konum'), findsOneWidget);
      expect(find.text('Engellendi'), findsOneWidget);
      expect(grant, findsNothing);
      await tap(tester, settings);
      expect(location.settings, 1);
      expect(location.requests, 0);
      expect(location.changes, isEmpty);
      location.emit(
        const LocationState(
          enabled: true,
          serviceEnabled: false,
          access: LocationAccess.granted,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('konumun gösterilemiyor'), findsOneWidget);
      expect(find.textContaining('Ayarlar > Konum'), findsOneWidget);
      expect(settings, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unknown, restricted and busy states never offer a permission prompt',
    (tester) async {
      await show(tester, const LocationState(enabled: false));
      expect(grant, findsNothing);
      await tap(tester, refresh);
      expect(location.checks, 1);
      location.emit(
        const LocationState(
          enabled: true,
          serviceEnabled: true,
          access: LocationAccess.restricted,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kısıtlı'), findsOneWidget);
      expect(grant, findsNothing);
      expect(settings, findsNothing);
      expect(tester.widget<Switch>(control).onChanged, isNotNull);
      for (final state in const [
        LocationState(
          enabled: false,
          saving: true,
          access: LocationAccess.denied,
        ),
        LocationState(
          enabled: false,
          busy: true,
          access: LocationAccess.denied,
        ),
      ]) {
        location.emit(state);
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(control).onChanged, isNull);
        expect(refresh, findsNothing);
        expect(grant, findsNothing);
      }
      expect(location.requests, 0);
    },
  );

  testWidgets(
    'retry reloads a failed preference, device errors leave the saved switch usable',
    (tester) async {
      await show(tester, const LocationState());
      expect(control, findsNothing);
      expect(find.textContaining('yükleniyor'), findsOneWidget);
      location.emit(
        const LocationState(failed: true, message: 'Ayar okunamadı.'),
      );
      await tester.pumpAndSettle();
      expect(control, findsNothing);
      expect(find.text('Ayar okunamadı.'), findsOneWidget);
      await tap(tester, find.text('Tekrar dene'));
      expect(location.checks, 1);
      expect(location.changes, isEmpty);
      location.emit(
        const LocationState(
          enabled: false,
          message: 'Telefonun konum ayarları okunamadı.',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Telefonun konum ayarları okunamadı.'), findsOneWidget);
      expect(refresh, findsOneWidget);
      expect(tester.widget<Switch>(control).value, isFalse);
      expect(tester.widget<Switch>(control).onChanged, isNotNull);
    },
  );
}

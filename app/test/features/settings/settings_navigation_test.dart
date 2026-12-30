import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/backdrop/auth_backdrop.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/screens/settings_screen.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const sections = {
    'Gizlilik ve güvenlik': 'İki adımlı doğrulama',
    'Bildirimler': 'Kampanya ve duyurular',
    'Abonelik ve ödeme': 'CityMate Premium',
    'Görünüm': 'Koyu',
    'Konum ve harita': 'Şehir seçimi',
    'Veri ve depolama': 'Çevrimdışı şehirler',
    'Dil ve bölge': 'Türkçe',
    'Erişilebilirlik': 'Hareketi azalt',
    'Yardım ve destek': 'Sık sorulan sorular',
    'Uygulama hakkında': 'Gizlilik Politikası',
  };

  Future<SharedPreferences> open(
    WidgetTester t, {
    bool dark = false,
    bool guest = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository(
      seed: const [
        SeedAccount(
          email: 'a@example.com',
          password: 'test',
          displayName: 'Deniz',
        ),
      ],
    );
    addTearDown(auth.dispose);
    if (guest) {
      await auth.resolveStoredSession();
    } else {
      await auth.signInWithEmail(email: 'a@example.com', password: 'test');
    }
    await t.binding.setSurfaceSize(
      dark ? const Size(320, 640) : const Size(390, 844),
    );
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(dark ? 1.8 : 1),
              disableAnimations: dark,
            ),
            child: child!,
          ),
          home: const SettingsScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    return prefs;
  }

  Future<void> tap(WidgetTester t, Finder item) async {
    if (item.hitTestable().evaluate().isEmpty) await t.ensureVisible(item);
    await t.pumpAndSettle();
    await t.tap(item);
    await t.pumpAndSettle();
  }

  test('each category glyph has at least 3:1 contrast on its tile', () {
    final light = AppColors.onBrand.computeLuminance();
    for (final section in Preference.values) {
      final contrast = (light + .05) / (section.tint.computeLuminance() + .05);
      expect(contrast, greaterThanOrEqualTo(3), reason: section.title);
    }
  });

  for (final dark in [false, true]) {
    testWidgets(
      'all categories open and return without exposing account actions, dark $dark',
      (t) async {
        await open(t, dark: dark);
        expect(find.byType(AuthBackdrop), findsOneWidget);
        expect(
          find.image(const AssetImage('assets/city/skyline.png')),
          dark ? findsNothing : findsOneWidget,
        );
        expect(find.text('Hesabım'), findsOneWidget);
        expect(find.text('Hesabımı sil'), findsNothing);
        expect(find.text('E-posta adresi'), findsNothing);
        for (final section in sections.entries) {
          expect(find.text(section.key), findsOneWidget);
          expect(find.text(section.value), findsNothing);
          await tap(t, find.text(section.key));
          expect(find.text(section.value), findsOneWidget);
          final emblem = find.descendant(
            of: find.byType(SettingsHeader),
            matching: find.byType(SettingsCategoryIcon),
          );
          if (dark) {
            // The compact fixture uses large type. Reserve space for the title.
            expect(emblem, findsNothing);
          } else {
            final category = Preference.values.singleWhere(
              (p) => p.title == section.key,
            );
            final mark = t.widget<SettingsCategoryIcon>(emblem);
            expect(mark.icon, category.icon);
            expect(mark.tint, category.tint);
          }
          expect(find.text('Ayarlar'), findsNothing);
          expect(t.takeException(), isNull);
          await tap(t, find.byTooltip('Geri'));
          expect(find.text('Ayarlar'), findsOneWidget);
        }
      },
    );
  }

  testWidgets('search handles Turkish, no matches, account and clearing', (
    t,
  ) async {
    await open(t, dark: true);
    await tap(t, find.byTooltip('Ayarlarda ara'));
    final input = find.byType(TextField);
    await t.enterText(input, 'ABC123');
    await t.pumpAndSettle();
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);
    await tap(t, find.byTooltip('Aramayı temizle'));
    expect(find.text('Sonuç bulunamadı'), findsNothing);
    await t.enterText(input, 'gorunum');
    await t.pumpAndSettle();
    expect(find.text('Görünüm'), findsOneWidget);
    expect(find.text('Bildirimler'), findsNothing);
    await tap(t, find.text('Görünüm'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(t.widget<TextField>(input).controller!.text, 'gorunum');
    await t.enterText(input, 'sifre degistir');
    await t.pumpAndSettle();
    expect(find.text('Hesabım'), findsOneWidget);
    await t.enterText(input, 'e posta');
    await t.pumpAndSettle();
    await tap(t, find.text('Hesabım'));
    expect(find.text('E-posta adresi'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Bildirimler'), findsOneWidget);
    expect(input, findsNothing);
  });

  testWidgets(
    'guest can change theme, see planned services and open help, but cannot give consent',
    (t) async {
      final prefs = await open(t, guest: true);
      expect(find.text('Giriş yapın'), findsOneWidget);
      await tap(t, find.text('Görünüm'));
      await tap(t, find.text('Koyu'));
      expect(prefs.getString('theme_mode'), 'dark');
      await tap(t, find.byTooltip('Geri'));
      await tap(t, find.text('Bildirimler'));
      expect(find.byType(Switch), findsNothing);
      await tap(t, find.text('Sessiz saatler'));
      expect(find.text('Anladım'), findsOneWidget);
      await tap(t, find.text('Anladım'));
      await tap(t, find.byTooltip('Geri'));
      await tap(t, find.text('Yardım ve destek'));
      await tap(t, find.text('Sık sorulan sorular'));
      expect(find.text('Şehrimi nasıl değiştiririm?'), findsOneWidget);
    },
  );
}

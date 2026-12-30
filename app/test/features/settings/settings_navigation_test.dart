import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/backdrop/auth_backdrop.dart';
import 'package:citymate/design_system/components/controls/brand_ring.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/map/application/map_view_mode.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/screens/settings_screen.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedPreference extends MapViewPreference {
  final write = Completer<bool>();
  int attempts = 0;

  @override
  Future<bool> save(MapViewMode mode) =>
      ++attempts == 1 ? write.future : super.save(mode);
}

class _UnitPreferences extends Fake implements SharedPreferences {
  final write = Completer<bool>();
  String value = 'mi';
  int attempts = 0;

  @override
  Object? get(String key) => value;

  @override
  Future<bool> setString(String key, String next) async {
    value = next;
    return ++attempts == 1 ? write.future : true;
  }

  @override
  Future<void> reload() async => value = 'mi';
}

void main() {
  setUp(() {
    final still = AmbientMotion.debugStill;
    AmbientMotion.debugStill = true;
    addTearDown(() => AmbientMotion.debugStill = still);
  });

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
    double? scale,
    MapViewPreference? mapPreference,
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
    final textScale = scale ?? (dark ? 1.8 : 1.0);
    final largeType = textScale > 1;
    await t.binding.setSurfaceSize(
      largeType ? const Size(320, 640) : const Size(390, 844),
    );
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          sharedPreferencesProvider.overrideWithValue(prefs),
          if (mapPreference != null)
            mapViewModeProvider.overrideWith(() => mapPreference),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations:
                  largeType || MediaQuery.disableAnimationsOf(context),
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
        final ring = t.widget<BrandRing>(find.byType(BrandRing));
        expect(ring.glow, isTrue);
        final card = t.widget<Material>(
          find
              .ancestor(
                of: find.text('Hesabım'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(
          card.color,
          dark ? AppColors.darkSurface : AppColors.lightSurface,
        );
        expect(card.borderRadius, BorderRadius.circular(settingsRadius));
        expect(ring.borderRadius, card.borderRadius);
        expect(card.clipBehavior, Clip.antiAlias);
        expect(
          find.image(const AssetImage('assets/city/skyline.png')),
          findsNothing,
        );
        expect(find.text('Hesabım'), findsOneWidget);
        expect(find.text('Hesabımı sil'), findsNothing);
        expect(find.text('E-posta adresi'), findsNothing);
        for (final section in sections.entries) {
          expect(find.text(section.key), findsOneWidget);
          expect(find.text(section.value), findsNothing);
          await tap(t, find.text(section.key));
          expect(find.text(section.value), findsOneWidget);
          if (section.key == Preference.appearance.title) {
            expect(find.text('Harita teması'), findsNothing);
            expect(find.text('VARSAYILAN HARİTA GÖRÜNÜMÜ'), findsOneWidget);
            expect(find.text('YAZI BOYUTU'), findsOneWidget);
            expect(find.text('YAKINDA'), findsNothing);
          }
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

  SettingsRow row(WidgetTester t, String label) =>
      t.widget<SettingsRow>(find.widgetWithText(SettingsRow, label));

  for (final dark in [false, true]) {
    testWidgets(
      'default map view persists independently of theme, dark $dark',
      (t) async {
        final prefs = await open(t, dark: dark, guest: !dark, scale: 1.8);
        await tap(t, find.text('Görünüm'));
        expect(row(t, 'Sokak').selected, isTrue);
        expect(row(t, 'Uydu').selected, isFalse);
        expect(find.textContaining('2025 yazına ait'), findsOneWidget);
        await tap(t, find.text('Uydu'));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        expect(row(t, 'Uydu').selected, isTrue);
        expect(row(t, 'Sokak').selected, isFalse);
        await tap(t, find.text('Koyu'));
        expect(row(t, 'Koyu').selected, isTrue);
        await prefs.reload();
        ProviderScope.containerOf(
          t.element(find.byType(PreferencePage)),
        ).invalidate(mapViewModeProvider);
        await t.pumpAndSettle();
        expect(row(t, 'Uydu').selected, isTrue);
        await tap(t, find.text('Sokak'));
        expect(row(t, 'Sokak').selected, isTrue);
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final dark in [false, true]) {
    testWidgets('distance unit persists on this device, dark $dark', (t) async {
      final prefs = await open(t, dark: dark, guest: !dark, scale: 2.16);
      await tap(t, find.text('Konum ve harita'));
      expect(find.text('MESAFE BİRİMİ'), findsOneWidget);
      expect(
        find.text('Harita ölçeği seçtiğin birimle gösterilir.'),
        findsOneWidget,
      );
      expect(row(t, 'Kilometre (km)').selected, isTrue);
      final miles = find.text('Mil (mi)');
      await tap(t, miles);
      await prefs.reload();
      expect(prefs.getString('distance_unit'), 'mi');
      expect(row(t, 'Kilometre (km)').selected, isFalse);
      expect(
        t.getSemantics(miles),
        containsSemantics(isSelected: true, hasTapAction: true),
      );
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
      await tap(t, find.text('Kilometre (km)'));
      expect(prefs.getString('distance_unit'), 'km');
      expect(row(t, 'Mil (mi)').selected, isFalse);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('failed distance unit changes roll back and allow retry', (
    t,
  ) async {
    final prefs = _UnitPreferences();
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PreferencePage(section: Preference.location),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(row(t, 'Mil (mi)').selected, isTrue);
    final km = find.text('Kilometre (km)');
    await t.tap(km);
    await t.tap(km);
    await t.pump();
    expect(prefs.attempts, 1);
    expect(find.text('Kaydediliyor…'), findsOneWidget);
    prefs.write.complete(false);
    await t.pumpAndSettle();
    expect(find.textContaining('Mesafe birimi kaydedilemedi'), findsOneWidget);
    expect(row(t, 'Mil (mi)').selected, isTrue);
    expect(prefs.value, 'mi');
    await tap(t, km);
    expect(row(t, 'Kilometre (km)').selected, isTrue);
    expect(prefs.value, 'km');
    expect(find.textContaining('Mesafe birimi kaydedilemedi'), findsNothing);
  });

  testWidgets(
    'a failed map preference write keeps the check mark and allows retry',
    (t) async {
      final delayed = _DelayedPreference();
      await open(t, mapPreference: delayed);
      await tap(t, find.text('Görünüm'));
      await t.tap(find.text('Uydu'));
      await t.tap(find.text('Uydu'));
      await t.pump();
      expect(delayed.attempts, 1);
      expect(row(t, 'Sokak').selected, isTrue);
      delayed.write.complete(false);
      await t.pumpAndSettle();
      expect(
        find.textContaining('Harita görünümü kaydedilemedi'),
        findsOneWidget,
      );
      expect(row(t, 'Sokak').selected, isTrue);
      await tap(t, find.text('Uydu'));
      expect(row(t, 'Uydu').selected, isTrue);
      expect(
        find.textContaining('Harita görünümü kaydedilemedi'),
        findsNothing,
      );
    },
  );

  testWidgets('map sources include the imagery credit for all provinces', (
    t,
  ) async {
    await open(t, dark: true);
    await tap(t, find.text('Uygulama hakkında'));
    await tap(t, find.text('Harita kaynakları'));
    expect(find.textContaining('81 il'), findsOneWidget);
    expect(find.textContaining('Sentinel-2'), findsOneWidget);
    expect(
      find.textContaining('Contains modified Copernicus Sentinel data (2025)'),
      findsOneWidget,
    );
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('guest sees one sign-in action and cannot request store access', (
    tester,
  ) async {
    await open(tester, guest: true);
    await tap(tester, find.text('Abonelik ve ödeme'));
    expect(find.text('CityMate Premium'), findsOneWidget);
    expect(find.text('Giriş yapın'), findsOneWidget);
    expect(find.text('Ücretsiz'), findsNothing);
    expect(find.text('YAKINDA'), findsNothing);
    expect(find.text('Satın alımları geri yükle'), findsNothing);
    await tap(tester, find.byTooltip('Geri'));
    expect(find.text('Ayarlar'), findsOneWidget);
  });

  testWidgets('guest profile ring follows live changes to reduced motion', (
    t,
  ) async {
    AmbientMotion.debugStill = false;
    final device = t.binding.platformDispatcher;
    const reduced = FakeAccessibilityFeatures(disableAnimations: true);
    device.accessibilityFeaturesTestValue = reduced;
    addTearDown(device.clearAccessibilityFeaturesTestValue);
    await open(t, guest: true);
    expect(find.byType(BrandRing), findsOneWidget);
    final avatar = t.element(find.byType(CircleAvatar));
    expect(t.binding.hasScheduledFrame, isFalse);
    device.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.binding.hasScheduledFrame, isTrue);
    expect(t.element(find.byType(CircleAvatar)), same(avatar));
    device.accessibilityFeaturesTestValue = reduced;
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.binding.hasScheduledFrame, isFalse);
    expect(t.element(find.byType(CircleAvatar)), same(avatar));
  });

  testWidgets('the profile light pauses offscreen and resumes on return', (
    t,
  ) async {
    await open(t);
    await t.binding.setSurfaceSize(const Size(390, 460));
    await t.pumpAndSettle();
    final scroll = t.state<ScrollableState>(find.byType(Scrollable).first);
    final ring = t.element(find.byType(BrandRing));
    expect(TickerMode.of(ring), isTrue);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await t.pumpAndSettle();
    expect(TickerMode.of(ring), isFalse);
    scroll.position.jumpTo(0);
    await t.pumpAndSettle();
    expect(TickerMode.of(ring), isTrue);
  });

  testWidgets(
    'storage search opens the real cache action and keeps device preferences',
    (t) async {
      final prefs = await open(t);
      await prefs.setString('map_view', 'satellite');
      await prefs.setString('distance_unit', 'mi');
      const channel = MethodChannel('plugins.flutter.io/maplibre_gl');
      final messenger = t.binding.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tap(t, find.byTooltip('Ayarlarda ara'));
      await t.enterText(find.byType(TextField), 'onbellegi temizle');
      await t.pumpAndSettle();
      expect(find.text('Veri ve depolama'), findsOneWidget);
      await tap(t, find.text('Veri ve depolama'));
      final action = find.text('Önbelleği temizle');
      final pending = find.text('YAKINDA');
      expect(t.getTopLeft(action).dy, lessThan(t.getTopLeft(pending).dy));
      expect(
        t.getTopLeft(find.text('Çevrimdışı şehirler')).dy,
        greaterThan(t.getTopLeft(pending).dy),
      );
      await tap(t, action);
      expect(calls, isEmpty);
      await tap(t, find.text('Temizle'));
      expect(calls, ['clearAmbientCache']);
      expect(find.text('Harita önbelleği temizlendi.'), findsOneWidget);
      await prefs.reload();
      expect(prefs.getString('map_view'), 'satellite');
      expect(prefs.getString('distance_unit'), 'mi');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await tap(t, find.byTooltip('Aramayı temizle'));
      expect(find.text('Hesabım'), findsOneWidget);
      expect(find.text('Giriş yap'), findsNothing);
    },
  );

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
    await t.enterText(input, 'metin buyut');
    await t.pumpAndSettle();
    expect(find.text('Görünüm'), findsOneWidget);
    await t.enterText(input, 'harita olcegi');
    await t.pumpAndSettle();
    expect(find.text('Konum ve harita'), findsOneWidget);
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
    'guest can change theme and open help but quiet hours require sign-in',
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
      expect(find.text('Anladım'), findsNothing);
      expect(find.text('Giriş yapın'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      await tap(t, find.byTooltip('Geri'));
      await tap(t, find.byTooltip('Geri'));
      await tap(t, find.text('Yardım ve destek'));
      await tap(t, find.text('Sık sorulan sorular'));
      expect(find.text('Şehrimi nasıl değiştiririm?'), findsOneWidget);
    },
  );
}

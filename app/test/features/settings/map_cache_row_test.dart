import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/features/settings/presentation/widgets/map_cache_row.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('plugins.flutter.io/maplibre_gl');
  const label = 'Önbelleği temizle';
  const success = 'Harita önbelleği temizlendi.';
  const progress = 'Temizleniyor… Bu sayfadan çıkabilirsin.';
  const error = 'Önbellek temizlenemedi. Tekrar denemek için dokun.';
  final calls = <MethodCall>[];
  late Future<void> Function() clear;

  setUp(() {
    calls.clear();
    clear = () async {};
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (call) {
            calls.add(call);
            return clear();
          });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  Future<void> open(WidgetTester t) async {
    await t.tap(find.text('Aç'));
    await t.pumpAndSettle();
  }

  Future<void> start(
    WidgetTester t, {
    bool dark = false,
    bool large = false,
  }) async {
    await t.binding.setSurfaceSize(
      large ? const Size(320, 640) : const Size(390, 844),
    );
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(large ? 2.16 : 1),
              disableAnimations: large,
            ),
            child: child!,
          ),
          routes: {
            '/storage': (_) => Scaffold(
              body: ListView(
                children: const [
                  SettingsGroup(children: [MapCacheRow()]),
                ],
              ),
            ),
          },
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.pushNamed(context, '/storage'),
                child: const Text('Aç'),
              ),
            ),
          ),
        ),
      ),
    );
    await open(t);
  }

  Future<void> tap(WidgetTester t, String text) async {
    await t.tap(find.text(text));
    await t.pumpAndSettle();
  }

  testWidgets(
    'confirmation explains scope and never clears on cancel or back',
    (t) async {
      await start(t);
      final data = t.getSemantics(find.text(label)).getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, contains('Geçici harita dosyalarını sil.'));
      // Two activations of the same row before the sheet's first frame.
      final activate = t.widget<SettingsRow>(find.byType(SettingsRow)).onTap!;
      activate();
      activate();
      await t.pumpAndSettle();
      expect(
        find.text('Harita önbelleği', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.textContaining('internet'), findsOneWidget);
      expect(find.textContaining('oturumun ve tercihlerin'), findsOneWidget);
      await tap(t, 'Vazgeç');
      expect(find.byType(BottomSheet), findsNothing);
      await tap(t, label);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(calls, isEmpty);
    },
  );

  testWidgets('repeated confirmation never closes the storage page', (t) async {
    await start(t);
    await tap(t, label);
    final confirm = t.widget<PulseButton>(find.byType(PulseButton)).onPressed!;
    confirm();
    confirm();
    await t.pumpAndSettle();
    expect(find.text(success), findsOneWidget);
    expect(calls.single.method, 'clearAmbientCache');
  });

  for (final dark in [false, true]) {
    testWidgets('only clears the ambient cache, large type, dark $dark', (
      t,
    ) async {
      await start(t, dark: dark, large: true);
      await tap(t, label);
      for (final button in [
        find.widgetWithText(TextButton, 'Vazgeç'),
        find.byType(PulseButton),
      ]) {
        expect(t.getSize(button).height, greaterThanOrEqualTo(48));
        expect(button.hitTestable(), findsOneWidget);
      }
      await t.ensureVisible(find.textContaining('internet'));
      await t.pumpAndSettle();
      expect(find.text('Vazgeç').hitTestable(), findsOneWidget);
      expect(find.text('Temizle').hitTestable(), findsOneWidget);
      await tap(t, 'Temizle');
      expect(calls.single.method, 'clearAmbientCache');
      expect(calls.single.arguments, isNull);
      expect(find.text(success), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'pending operation survives reopening and ignores repeated taps',
    (t) async {
      final gate = Completer<void>();
      clear = () => gate.future;
      await start(t);
      await tap(t, label);
      await tap(t, 'Temizle');
      expect(find.text(progress), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await open(t);
      await t.pump(const Duration(minutes: 1));
      expect(find.text(progress), findsOneWidget);
      await tap(t, label);
      expect(find.byType(BottomSheet), findsNothing);
      gate.complete();
      await t.pumpAndSettle();
      expect(find.text(success), findsOneWidget);
      expect(calls, hasLength(1));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await open(t);
      expect(find.text(success), findsNothing);
    },
  );

  testWidgets('native error and missing plugin are private and retryable', (
    t,
  ) async {
    await start(t);
    for (final failure in [
      PlatformException(code: 'private'),
      MissingPluginException(),
    ]) {
      clear = () async => throw failure;
      await tap(t, label);
      await tap(t, 'Temizle');
      expect(find.text(error), findsOneWidget);
      expect(find.textContaining('private'), findsNothing);
      expect(find.text(success), findsNothing);
    }
    clear = () async {};
    await tap(t, label);
    await tap(t, 'Temizle');
    expect(find.text(success), findsOneWidget);
    expect(
      calls.map((call) => call.method),
      List.filled(3, 'clearAmbientCache'),
    );
  });

  testWidgets('late reply cannot notify a disposed scope', (t) async {
    final gate = Completer<void>();
    clear = () => gate.future;
    await start(t);
    await tap(t, label);
    await tap(t, 'Temizle');
    await t.pumpWidget(const SizedBox.shrink());
    gate.complete();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}

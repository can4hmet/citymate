import 'dart:async';

import 'package:citymate/app.dart';
import 'package:citymate/core/auth/app_lock_controller.dart';
import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Theme extends ThemeModeController {
  _Theme(this.mode);
  final ThemeMode mode;
  @override
  ThemeMode build() => mode;
}

class _Guest extends AuthController {
  @override
  AuthState build() => const AuthState.guest();
}

class _Lock extends AppLockController {
  _Lock(this.initial);
  final AppLockState initial;
  final events = <AppLifecycleState>[];
  final changes = <bool>[];
  int reads = 0;
  int prompts = 0;

  @override
  AppLockState build() => initial;

  void emit(AppLockState next) {
    if (!identical(next, state)) state = next;
  }

  @override
  Future<void> load() async {
    reads++;
    state = const AppLockState(loading: true);
  }

  @override
  Future<void> unlock() async {
    prompts++;
    state = const AppLockState(enabled: true, locked: true, busy: true);
  }

  @override
  Future<void> setEnabled({required bool value}) async {
    changes.add(value);
    state = AppLockState(enabled: state.enabled, busy: true);
  }

  @override
  void lifecycle(AppLifecycleState state) => events.add(state);
}

void main() {
  late _Lock lock;
  late GoRouter router;
  late int taps;
  const locked = AppLockState(enabled: true, locked: true);
  const open = AppLockState(enabled: true);
  final heading = find.text('CityMate kilitli');
  final unlock = find.text('Kilidi aç');
  final button = find.text('Özel işlem');
  final field = find.byType(TextField);

  Future<void> show(
    WidgetTester tester, {
    AppLockState initial = open,
    bool small = false,
    bool settings = false,
  }) async {
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    taps = 0;
    lock = _Lock(initial);
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => settings
              ? const PreferencePage(section: Preference.privacy)
              : Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => taps++,
                      child: const Text('Özel işlem'),
                    ),
                  ),
                ),
        ),
        GoRoute(
          path: '/edit',
          builder: (_, _) => const Scaffold(
            body: TextField(
              decoration: InputDecoration(labelText: 'Gizli alan'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appLockControllerProvider.overrideWith(() => lock),
          appRouterProvider.overrideWithValue(router),
          authControllerProvider.overrideWith(_Guest.new),
          themeModeControllerProvider.overrideWith(
            () => _Theme(small ? ThemeMode.dark : ThemeMode.light),
          ),
        ],
        child: const CityMateApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'loading and read failure hide initial content until an explicit retry',
    (tester) async {
      await show(tester, initial: const AppLockState(loading: true));
      expect(button, findsNothing);
      expect(find.bySemanticsLabel('Özel işlem'), findsNothing);
      expect(find.text('Tekrar dene'), findsNothing);
      expect(unlock, findsNothing);
      expect(lock.reads, 0);
      expect(lock.prompts, 0);
      lock.emit(
        const AppLockState(readFailed: true, message: 'Ayar okunamadı.'),
      );
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      expect(find.text('Ayar okunamadı.'), findsOneWidget);
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(lock.reads, 1);
      expect(button, findsNothing);
      lock.emit(locked);
      await tester.pumpAndSettle();
      expect(heading, findsOneWidget);
      expect(lock.prompts, 0);
      await tester.tap(unlock);
      await tester.pumpAndSettle();
      expect(lock.prompts, 1);
      expect(button, findsNothing);
      lock.emit(open);
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
    },
  );

  testWidgets(
    'lock excludes focused fields and consumes back while preserving the route',
    (tester) async {
      await show(tester);
      unawaited(router.push<void>('/edit'));
      await tester.pumpAndSettle();
      await tester.enterText(field, 'taslak');
      await tester.pump();
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      final focus = editable.widget.focusNode;
      expect(focus.hasFocus, isTrue);
      lock.emit(locked);
      await tester.pumpAndSettle();
      expect(field, findsNothing);
      expect(find.bySemanticsLabel(RegExp('Gizli alan|taslak')), findsNothing);
      expect(focus.hasFocus, isFalse);
      focus.requestFocus();
      await tester.pump();
      expect(focus.hasFocus, isFalse);
      expect(await tester.binding.handlePopRoute(), isTrue);
      const channel = SystemChannels.backGesture;
      for (final call in const [
        MethodCall('startBackGesture', {'progress': 0.0, 'swipeEdge': 0}),
        MethodCall('commitBackGesture'),
      ]) {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(call),
          (_) {},
        );
      }
      await tester.pumpAndSettle();
      expect(router.canPop(), isTrue);
      expect(lock.prompts, 0);
      lock.emit(open);
      await tester.pumpAndSettle();
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(editable),
      );
      expect(editable.widget.controller.text, 'taslak');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
    },
  );

  testWidgets('locking cancels a pending tap and blocks new touches', (
    tester,
  ) async {
    await show(tester);
    final point = tester.getCenter(button);
    final tap = await tester.startGesture(point);
    lock.emit(locked);
    await tester.pumpAndSettle();
    await tap.up();
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    expect(taps, 0);
    lock.emit(open);
    await tester.pumpAndSettle();
    await tester.tap(button);
    expect(taps, 1);
  });

  testWidgets('lifecycle has one observer and does not trigger any prompts', (
    tester,
  ) async {
    await show(tester, initial: locked);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(lock.events, [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(lock.prompts, 0);
    expect(lock.reads, 0);
    await tester.pumpWidget(const SizedBox.shrink());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(lock.events.length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'accessible dark lock fits large text, keeps failed unlock visible and blocks repeated taps',
    (tester) async {
      await show(
        tester,
        small: true,
        initial: const AppLockState(
          enabled: true,
          locked: true,
          message: 'Kimlik doğrulanamadı. Tekrar dene.',
        ),
      );
      expect(find.textContaining('Kimlik doğrulanamadı'), findsOneWidget);
      await tester.ensureVisible(unlock);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.tap(unlock);
      await tester.tap(unlock);
      await tester.pumpAndSettle();
      expect(lock.prompts, 1);
      expect(button, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'one switch reflects confirmed device preference and exposes failures',
    (tester) async {
      await show(
        tester,
        initial: const AppLockState(),
        settings: true,
        small: true,
      );
      final control = find.byType(Switch);
      final label = find.text('Uygulama kilidi');
      expect(label, findsOneWidget);
      expect(find.textContaining('biyometrik'), findsOneWidget);
      expect(find.textContaining('ekran kilidi'), findsOneWidget);
      expect(tester.widget<Switch>(control).value, isFalse);
      await tester.ensureVisible(label);
      await tester.pumpAndSettle();
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(lock.changes, [true]);
      expect(tester.widget<Switch>(control).onChanged, isNull);
      lock.emit(const AppLockState(message: 'Ekran kilidi ayarlayın.'));
      await tester.pumpAndSettle();
      expect(find.text('Ekran kilidi ayarlayın.'), findsOneWidget);
      expect(tester.widget<Switch>(control).value, isFalse);
      lock.emit(open);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(control).value, isTrue);
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(lock.changes, [true, false]);
      expect(tester.takeException(), isNull);
    },
  );
}

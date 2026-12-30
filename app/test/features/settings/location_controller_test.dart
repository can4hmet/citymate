import 'dart:async';

import 'package:citymate/core/auth/app_lock_controller.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:citymate/features/settings/application/location_controller.dart';
import 'package:citymate/features/settings/data/location_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../map/fake_map_surface.dart';

const _user = AppUser(
  id: 'account',
  displayName: 'Deniz',
  accountType: AccountType.user,
  isEmailConfirmed: true,
);

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.guest();
  void signIn({bool challenge = false}) {
    state = AuthState.authenticated(
      _user,
      sessionKey: Object(),
      registration: RegistrationStatus.accepted,
      requiresSecondFactor: challenge,
    );
  }
}

class _Lock extends AppLockController {
  @override
  AppLockState build() => const AppLockState();
  void protect() => state = const AppLockState(enabled: true, locked: true);
}

class _Repo implements LocationRepository {
  bool guest = false;
  bool account = false;
  bool offline = false;
  int writes = 0;
  int reads = 0;
  Completer<bool>? pending;

  @override
  Future<bool> read(AuthState session) async {
    reads++;
    if (offline) throw StateError('private');
    return session is AuthGuest ? guest : account;
  }

  @override
  Future<bool> write(AuthState session, {required bool enabled}) async {
    writes++;
    if (offline) throw StateError('private');
    if (pending != null) return pending!.future;
    if (session is AuthGuest) {
      guest = enabled;
    } else {
      account = enabled;
    }
    return enabled;
  }
}

class _Device extends LocationDevice {
  LocationAccess status = LocationAccess.granted;
  bool available = true;
  int requests = 0;
  @override
  Future<LocationAccess> access({bool request = false}) async {
    if (request) requests++;
    return status;
  }

  @override
  Future<bool> serviceEnabled() async => available;
  @override
  Future<bool> openSettings() async => false;
}

class _BrokenPrefs extends Fake implements SharedPreferences {
  bool cached = false;

  @override
  Future<bool> setBool(String key, bool value) async {
    cached = value;
    throw StateError('Disk full');
  }

  @override
  Future<void> reload() async {
    cached = false;
  }

  @override
  bool getBool(String key) => cached;
}

void main() {
  late _Repo repo;
  late _Device device;
  late _Auth auth;
  late _Lock lock;
  late FakeMapSurface surface;
  late ProviderContainer container;
  late LocationController controller;
  final provider = locationControllerProvider;
  LocationState current() => container.read(provider);
  Future<void> start(WidgetTester t) async {
    surface = FakeMapSurface();
    auth = _Auth();
    lock = _Lock();
    container = ProviderContainer.test(
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        appLockControllerProvider.overrideWith(() => lock),
        locationRepositoryProvider.overrideWithValue(repo),
        locationDeviceProvider.overrideWithValue(device),
        mapSurfaceBuilderProvider.overrideWithValue(surface.build),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: CityMapView(
              initialCamera: CameraPosition(
                target: LatLng(36.7, 33.7),
                zoom: 8,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    controller = container.read(provider.notifier);
  }

  setUp(() {
    repo = _Repo();
    device = _Device();
  });

  testWidgets(
    'Opt-in, OS grant, service, visible route and unlocked app are all required',
    (t) async {
      device.status = LocationAccess.denied;
      await start(t);
      expect(surface.last.showLocation, isFalse);
      await controller.setEnabled(value: true);
      await t.pump();
      expect(repo.guest, isTrue);
      expect(repo.account, isFalse);
      expect(device.requests, 0);
      expect(surface.last.showLocation, isFalse);
      device.status = LocationAccess.granted;
      await controller.requestPermission();
      await t.pump();
      expect(device.requests, 1);
      expect(surface.last.showLocation, isTrue);
      final nav = Navigator.of(t.element(find.byType(CityMapView)));
      unawaited(
        nav.push<void>(MaterialPageRoute(builder: (_) => const SizedBox())),
      );
      await t.pumpAndSettle();
      expect(surface.last.showLocation, isFalse);
      nav.pop();
      await t.pumpAndSettle();
      expect(surface.last.showLocation, isTrue);
      lock.protect();
      await t.pump();
      expect(surface.last.showLocation, isFalse);
    },
  );

  testWidgets(
    'Revoking permissions or disabling service while away stops showing location',
    (t) async {
      repo.guest = true;
      await start(t);
      expect(surface.last.showLocation, isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      expect(surface.last.showLocation, isFalse);
      device.available = false;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(surface.last.showLocation, isFalse);
      expect(current().serviceEnabled, isFalse);
      device
        ..status = LocationAccess.blocked
        ..available = true;
      await controller.refresh();
      await t.pump();
      expect(surface.last.showLocation, isFalse);
      expect(current().access, LocationAccess.blocked);
      await controller.openSettings();
      expect(current().message, isNotNull);
      expect(device.requests, 0);
    },
  );

  testWidgets(
    'Offline opt-out immediately hides location without claiming a save',
    (t) async {
      repo.guest = true;
      await start(t);
      repo.offline = true;
      final save = controller.setEnabled(value: false);
      expect(container.read(mapLocationVisibleProvider), isFalse);
      await save;
      await t.pump();
      expect(current().enabled, isNull);
      expect(current().failed, isTrue);
      expect(current().message, isNot(contains('private')));
      expect(surface.last.showLocation, isFalse);
      repo.offline = false;
      await controller.refresh();
      await controller.setEnabled(value: false);
      await t.pump();
      expect(repo.guest, isFalse);
      expect(surface.last.showLocation, isFalse);
    },
  );

  testWidgets(
    'Guest and account do not share preferences, old writes cannot follow a new login',
    (t) async {
      repo.guest = true;
      await start(t);
      auth.signIn();
      await t.pumpAndSettle();
      expect(current().guest, isFalse);
      expect(surface.last.showLocation, isFalse);
      repo.pending = Completer<bool>();
      final save = controller.setEnabled(value: true);
      await controller.setEnabled(value: true);
      expect(repo.writes, 1);
      auth.signIn();
      await t.pumpAndSettle();
      repo.pending!.complete(true);
      await save;
      await t.pumpAndSettle();
      expect(current().enabled, isFalse);
      expect(surface.last.showLocation, isFalse);
      final reads = repo.reads;
      auth.signIn(challenge: true);
      await t.pumpAndSettle();
      await controller.refresh();
      expect(repo.reads, reads);
      expect(current().failed, isTrue);
    },
  );

  testWidgets('Android approximate-only grants survive request and refresh', (
    t,
  ) async {
    const permission = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    const android = MethodChannel('citymate/location');
    final messenger = t.binding.defaultBinaryMessenger;
    var coarse = false;
    var prompts = 0;
    messenger
      ..setMockMethodCallHandler(permission, (call) async {
        if (call.method == 'requestPermissions') {
          prompts++;
          return {
            Permission.locationWhenInUse.value: PermissionStatus.denied.index,
          };
        }
        expect(call.method, 'checkPermissionStatus');
        return PermissionStatus.denied.index;
      })
      ..setMockMethodCallHandler(android, (call) async {
        expect(call.method, 'hasForegroundPermission');
        return coarse;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(permission, null)
        ..setMockMethodCallHandler(android, null);
    });
    final os = LocationDevice();
    expect(await os.access(), LocationAccess.denied);
    coarse = true;
    expect(await os.access(request: true), LocationAccess.granted);
    expect(await os.access(), LocationAccess.granted);
    expect(prompts, 1);
    coarse = false;
    expect(await os.access(), LocationAccess.denied);
  });

  testWidgets(
    'Returning to a map during an opt-out retains the in-flight write',
    (t) async {
      repo.guest = true;
      await start(t);
      repo.pending = Completer<bool>();
      final save = controller.setEnabled(value: false);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      final watch = container.listen(mapLocationVisibleProvider, (_, _) {});
      addTearDown(watch.close);
      expect(watch.read(), isFalse);
      expect(current().saving, isTrue);
      repo.pending!.complete(false);
      await save;
      expect(current().enabled, isFalse);
      expect(repo.reads, 1);
    },
  );

  test(
    'Guest platform write exception discards the speculative cache',
    () async {
      final client = sb.SupabaseClient('http://127.0.0.1:1', 'local-test');
      addTearDown(client.dispose);
      final repository = SupabaseLocationRepository(
        client,
        _BrokenPrefs(),
        () => const AuthState.guest(),
      );
      await expectLater(
        repository.write(const AuthState.guest(), enabled: true),
        throwsStateError,
      );
      expect(await repository.read(const AuthState.guest()), isFalse);
    },
  );
}

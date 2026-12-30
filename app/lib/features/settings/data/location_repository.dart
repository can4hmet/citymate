import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as os;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

final locationRepositoryProvider = Provider<LocationRepository?>((ref) => null);
final locationDeviceProvider = Provider<LocationDevice>(
  (ref) => LocationDevice(),
);

enum LocationAccess { unknown, denied, blocked, restricted, granted }

/// Read OS permissions without ever asking the OS for coordinates.
class LocationDevice {
  static const _android = MethodChannel('citymate/location');
  static const os.PermissionWithService _permission =
      os.Permission.locationWhenInUse;

  Future<LocationAccess> access({bool request = false}) async {
    final status = request
        ? await _permission.request()
        : await _permission.status;
    // The Android permission group can report the strictest status of
    // COARSE + FINE. MapLibre accepts either, so retain approximate grants.
    if (defaultTargetPlatform == TargetPlatform.android &&
        status != os.PermissionStatus.granted &&
        (await _android.invokeMethod<bool>('hasForegroundPermission') ??
            false)) {
      return LocationAccess.granted;
    }
    return switch (status) {
      os.PermissionStatus.granted => LocationAccess.granted,
      os.PermissionStatus.permanentlyDenied => LocationAccess.blocked,
      os.PermissionStatus.denied => LocationAccess.denied,
      _ => LocationAccess.restricted,
    };
  }

  Future<bool> serviceEnabled() async =>
      await _permission.serviceStatus == os.ServiceStatus.enabled;

  Future<bool> openSettings() => os.openAppSettings();
}

abstract interface class LocationRepository {
  Future<bool> read(AuthState session);
  Future<bool> write(AuthState session, {required bool enabled});
}

class SupabaseLocationRepository implements LocationRepository {
  SupabaseLocationRepository(this._client, this._prefs, this._current);
  final sb.SupabaseClient _client;
  final SharedPreferences _prefs;
  final AuthState Function() _current;
  static const _guestKey = 'citymate.guest.showMapLocation';
  static const _timeout = Duration(seconds: 12);

  void _check(AuthState session) {
    final active = _current();
    if (!active.isResolved ||
        active.requiresPasswordReset ||
        active.requiresSecondFactor ||
        active.needsRegistration ||
        !identical(session.sessionKey, active.sessionKey) ||
        active.user?.id != session.user?.id ||
        active.user?.id != _client.auth.currentUser?.id) {
      throw StateError('Inactive account');
    }
  }

  Future<bool> _sync(AuthState session, {bool? enabled}) async {
    _check(session);
    if (session is AuthGuest) {
      if (enabled != null) {
        // SharedPreferences updates its memory cache before a platform
        // write. Discard the speculative value even on a thrown error.
        try {
          if (!await _prefs.setBool(_guestKey, enabled)) {
            throw StateError('Guest preference was not persisted');
          }
        } on Object {
          await _prefs.reload();
          rethrow;
        }
      }
      _check(session);
      return _prefs.getBool(_guestKey) ?? false;
    }

    // Bind the request to the initiating session, even if the HTTP client
    // refreshes its default credentials while another sign-in completes.
    final current = _client.auth.currentSession!;
    final call = enabled == null
        ? _client.rpc<bool>('get_map_location_enabled')
        : _client.rpc<bool>(
            'set_map_location_enabled',
            params: {'p_enabled': enabled},
          );
    final value = await call
        .setHeader('Authorization', 'Bearer ${current.accessToken}')
        .timeout(_timeout);
    _check(session);
    if (enabled != null && value != enabled) {
      throw StateError('Unexpected location preference');
    }
    return value;
  }

  @override
  Future<bool> read(AuthState session) => _sync(session);

  @override
  Future<bool> write(AuthState session, {required bool enabled}) =>
      _sync(session, enabled: enabled);
}

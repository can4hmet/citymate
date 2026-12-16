import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase Flutter's automatic persistSession callback has already lost the
/// event type. A recovery session saved there would look like a normal login
/// after a restart. Keep the SDK's restore and sign-out hooks, but inherit
/// the no-op write and save only sessions classified by the repository.
class SessionPersistence extends EmptyLocalStorage {
  SessionPersistence(this._storage);

  final LocalStorage _storage;
  Future<void> _pending = Future<void>.value();

  @override
  Future<void> initialize() => _storage.initialize();

  @override
  Future<bool> hasAccessToken() async {
    await _pending;
    return _storage.hasAccessToken();
  }

  @override
  Future<String?> accessToken() async {
    await _pending;
    return _storage.accessToken();
  }

  @override
  Future<void> removePersistedSession() =>
      _enqueue(_storage.removePersistedSession);

  Future<void> save(Session session) =>
      _enqueue(() => _storage.persistSession(jsonEncode(session.toJson())));

  // An older write must never finish after a sign-out or recovery event.
  // Storage failures must not expose credentials in a platform error.
  Future<void> _enqueue(Future<void> Function() operation) {
    return _pending = _pending.then((_) async {
      try {
        await operation();
      } on Object {
        // The live session remains usable. A failed write must not leave
        // a different account available to restore.
        try {
          await _storage.removePersistedSession();
        } on Object {
          // The device's secure store is unavailable.
        }
      }
    });
  }
}

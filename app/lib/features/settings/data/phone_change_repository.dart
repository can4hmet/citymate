import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final phoneChangeRepositoryProvider = Provider<PhoneChangeRepository>(
  (ref) => const SupabasePhoneChangeRepository(null),
);

enum PhoneChangeFailure implements Exception {
  invalid,
  limited,
  expired,
  denied,
  unavailable,
  network,
}

class PhoneChallenge {
  const PhoneChallenge({required this.id, required this.current});
  final String id;
  final bool current;
}

abstract interface class PhoneChangeRepository {
  Future<String?> read(String userId);
  Future<PhoneChallenge> start(String userId, String phone);
  Future<PhoneChallenge?> verify(
    String userId,
    PhoneChallenge challenge,
    String code,
  );
}

/// Phone changes never sign in with SMS. The server owns both challenges
/// and the only operation allowed to replace a verified login number.
class SupabasePhoneChangeRepository implements PhoneChangeRepository {
  const SupabasePhoneChangeRepository(this._client);
  final SupabaseClient? _client;

  Future<T> _guard<T>(
    String id,
    Future<T> Function(SupabaseClient client) run,
  ) async {
    final client = _client;
    if (client == null) throw PhoneChangeFailure.unavailable;
    if (client.auth.currentUser?.id != id) throw PhoneChangeFailure.denied;
    try {
      final result = await run(client).timeout(const Duration(seconds: 22));
      if (client.auth.currentUser?.id != id) throw PhoneChangeFailure.denied;
      return result;
    } on PhoneChangeFailure {
      rethrow;
    } on TimeoutException {
      throw PhoneChangeFailure.network;
    } on SocketException {
      throw PhoneChangeFailure.network;
    } on AuthRetryableFetchException {
      throw PhoneChangeFailure.network;
    } on FunctionException catch (error) {
      throw switch (error.details) {
        {'error': 'invalid'} => PhoneChangeFailure.invalid,
        {'error': 'expired'} => PhoneChangeFailure.expired,
        {'error': 'limited'} => PhoneChangeFailure.limited,
        {'error': 'denied'} => PhoneChangeFailure.denied,
        _ when error.status == 401 => PhoneChangeFailure.denied,
        _ when error.status == 429 => PhoneChangeFailure.limited,
        _ => PhoneChangeFailure.unavailable,
      };
    } on Object {
      throw PhoneChangeFailure.unavailable;
    }
  }

  @override
  Future<String?> read(String userId) => _guard(userId, (client) async {
    final user = (await client.auth.getUser()).user;
    if (user == null || user.id != userId) throw PhoneChangeFailure.denied;
    final phone = user.phone;
    if (phone == null || phone.isEmpty) return null;
    if (user.phoneConfirmedAt == null) throw PhoneChangeFailure.denied;
    return phone.startsWith('+') ? phone : '+$phone';
  });

  Future<Object?> _send(String userId, Map<String, String> body) =>
      _guard(userId, (client) async {
        final result = await client.functions.invoke(
          'phone-change',
          body: {'userId': userId, ...body},
        );
        return result.data;
      });

  @override
  Future<PhoneChallenge> start(String userId, String phone) async {
    if (!RegExp(r'^\+905[0-9]{9}$').hasMatch(phone)) {
      throw PhoneChangeFailure.invalid;
    }
    final data = await _send(userId, {'phone': phone});
    return switch (data) {
      {'id': final String id, 'step': 'current'} when id.isNotEmpty =>
        PhoneChallenge(id: id, current: true),
      {'id': final String id, 'step': 'next'} when id.isNotEmpty =>
        PhoneChallenge(id: id, current: false),
      _ => throw PhoneChangeFailure.unavailable,
    };
  }

  @override
  Future<PhoneChallenge?> verify(
    String userId,
    PhoneChallenge challenge,
    String code,
  ) async {
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) throw PhoneChangeFailure.invalid;
    final data = await _send(userId, {'id': challenge.id, 'code': code});
    return switch (data) {
      {'id': final String id, 'step': 'next'}
          when challenge.current && id.isNotEmpty && id != challenge.id =>
        PhoneChallenge(id: id, current: false),
      {'step': 'done'} when !challenge.current => null,
      _ => throw PhoneChangeFailure.unavailable,
    };
  }
}

import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/premium/data/premium_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

final purchaseRestoreProvider = Provider<PurchaseRestore>(
  (ref) => throw StateError('Missing purchase restore service'),
);

final FutureProvider<RestoreOffer?> restoreOfferProvider =
    FutureProvider.autoDispose<RestoreOffer?>((ref) async {
      final session = ref.watch(authControllerProvider);
      if (!canReadPremium(session)) return null;
      return ref.watch(purchaseRestoreProvider).offer(session);
    }, retry: (_, _) => null);

enum RestoreResult {
  restored,
  expired,
  revoked,
  mismatch,
  limited,
  denied,
  notFound,
  cancelled,
  unavailable,
  unsupported,
  pending,
  busy,
  changed,
  unconfigured,
}

@immutable
class RestoreOffer {
  const RestoreOffer(this.sessionKey, this.store, this.products);
  final Object sessionKey;
  final String store;
  final List<String> products;
}

typedef RestoreInvoke =
    Future<Object?> Function(AuthState, Map<String, dynamic>);

/// Query owned subscriptions only. Proofs live just for this request and
/// are never put in widget state, local storage, exceptions or analytics.
class PurchaseRestore {
  PurchaseRestore({
    required AuthState Function() current,
    required RestoreInvoke invoke,
  }) : _current = current,
       _invoke = invoke;

  factory PurchaseRestore.supabase(
    sb.SupabaseClient client,
    AuthState Function() current,
  ) => PurchaseRestore(
    current: current,
    invoke: (session, body) async {
      final login = client.auth.currentSession;
      if (login == null || login.user.id != session.user?.id) {
        throw StateError('Inactive account');
      }
      try {
        final response = await client.functions.invoke(
          'restore-purchases',
          headers: {'Authorization': 'Bearer ${login.accessToken}'},
          body: body,
        );
        return response.data;
      } on sb.FunctionException catch (e) {
        if (e.status == 404) return {'result': 'unconfigured'};
        throw StateError('Store verification failed');
      }
    },
  );

  static const _native = MethodChannel('citymate/purchases');
  final AuthState Function() _current;
  final RestoreInvoke _invoke;
  bool _busy = false;

  bool _valid(AuthState session) {
    final now = _current();
    return canReadPremium(session) &&
        canReadPremium(now) &&
        identical(now.sessionKey, session.sessionKey) &&
        now.user?.id == session.user?.id;
  }

  Future<RestoreOffer?> offer(AuthState session) async {
    final store = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'google',
      TargetPlatform.iOS => 'apple',
      _ => null,
    };
    if (kIsWeb || store == null || !_valid(session)) return null;
    final value = await _invoke(session, {
      'store': store,
    }).timeout(const Duration(seconds: 15));
    if (!_valid(session)) return null;
    if (value case {'result': 'unconfigured'}) return null;
    if (value case {
      'result': 'ready',
      'products': final List<Object?> products,
    }) {
      if (products.isNotEmpty &&
          products.length <= 5 &&
          products.every((id) => id is String && id.isNotEmpty)) {
        return RestoreOffer(
          session.sessionKey,
          store,
          List<String>.unmodifiable(products),
        );
      }
    }
    throw StateError('Store verification unavailable');
  }

  Future<RestoreResult> restore(AuthState session, RestoreOffer offer) async {
    if (!identical(offer.sessionKey, session.sessionKey) || !_valid(session)) {
      return RestoreResult.changed;
    }
    if (_busy) return RestoreResult.busy;
    _busy = true;
    try {
      final purchases = await _native
          .invokeListMethod<String>('restore', {
            'products': offer.products,
          })
          .timeout(const Duration(minutes: 2));
      if (!_valid(session)) return RestoreResult.changed;
      if (purchases == null || purchases.any((item) => item.isEmpty)) {
        return RestoreResult.unavailable;
      }
      final proofs = purchases.toSet().toList();
      if (proofs.isEmpty) return RestoreResult.notFound;
      if (proofs.length > 5) return RestoreResult.unavailable;
      final response = await _invoke(session, {
        'store': offer.store,
        'proofs': proofs,
      }).timeout(const Duration(seconds: 35));
      if (!_valid(session)) return RestoreResult.changed;
      return switch (response) {
        {'result': 'restored'} => RestoreResult.restored,
        {'result': 'expired'} => RestoreResult.expired,
        {'result': 'revoked'} => RestoreResult.revoked,
        {'result': 'mismatch'} => RestoreResult.mismatch,
        {'result': 'limited'} => RestoreResult.limited,
        {'result': 'denied'} => RestoreResult.denied,
        {'result': 'not_found'} => RestoreResult.notFound,
        {'result': 'unconfigured'} => RestoreResult.unconfigured,
        _ => RestoreResult.unavailable,
      };
    } on PlatformException catch (e) {
      if (!_valid(session)) return RestoreResult.changed;
      return switch (e.code) {
        'cancelled' => RestoreResult.cancelled,
        'pending' => RestoreResult.pending,
        'unsupported' => RestoreResult.unsupported,
        _ => RestoreResult.unavailable,
      };
    } on Object {
      return _valid(session)
          ? RestoreResult.unavailable
          : RestoreResult.changed;
    } finally {
      _busy = false;
    }
  }
}

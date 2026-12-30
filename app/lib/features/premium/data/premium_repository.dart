import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

final premiumRepositoryProvider = Provider<PremiumRepository>(
  (ref) => throw StateError('Missing Premium repository'),
);

bool canReadPremium(AuthState session) =>
    session.isAuthenticated &&
    !session.needsRegistration &&
    !session.requiresSecondFactor &&
    !session.requiresPasswordReset;

class PremiumRepository {
  PremiumRepository.supabase(this._client, this._current);
  final sb.SupabaseClient _client;
  final AuthState Function() _current;

  void _check(AuthState session) {
    final now = _current();
    if (!canReadPremium(now) ||
        !identical(now.sessionKey, session.sessionKey) ||
        now.user?.id != session.user?.id ||
        now.user?.id != _client.auth.currentUser?.id) {
      throw StateError('Inactive account');
    }
  }

  Future<PremiumAccess> load(AuthState session) async {
    _check(session);
    final token = _client.auth.currentSession!.accessToken;
    final data = await _client
        .rpc<Map<String, dynamic>>('get_premium_status')
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 12));
    _check(session);
    return PremiumAccess.fromJson(data);
  }
}

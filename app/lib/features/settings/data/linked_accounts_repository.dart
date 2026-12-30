import 'dart:async';
import 'dart:io';

import 'package:citymate/features/auth/data/enabled_providers.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:url_launcher/url_launcher.dart';

final linkedAccountsRepositoryProvider = Provider<LinkedAccountsRepository>(
  (ref) => throw StateError('Missing identity provider'),
);

enum SocialProvider {
  google('Google'),
  apple('Apple')
  ;

  const SocialProvider(this.label);
  final String label;
}

class AccountMethod {
  const AccountMethod({
    required this.provider,
    this.identityId,
    this.email,
    this.available = true,
    this.canUnlink = false,
  });
  final SocialProvider provider;
  final String? identityId;
  final String? email;
  final bool available;
  final bool canUnlink;
  bool get linked => identityId != null;
}

enum AccountLinkFailure implements Exception {
  network,
  unavailable,
  disabled,
  protected,
  denied,
  conflict,
  limited,
}

abstract interface class LinkedAccountsRepository {
  Future<List<AccountMethod>> read(String userId);
  Future<void> link(String userId, SocialProvider provider);
  Future<void> unlink(String userId, AccountMethod method);
}

typedef _Snapshot = ({
  List<sb.UserIdentity> identities,
  List<AccountMethod> methods,
});

class SupabaseLinkedAccountsRepository implements LinkedAccountsRepository {
  SupabaseLinkedAccountsRepository(
    this._client,
    this._url,
    this._session, {
    Future<bool> Function(Uri)? openBrowser,
  }) : _open =
           openBrowser ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));

  final sb.SupabaseClient _client;
  final String _url;
  final AuthState Function() _session;
  final Future<bool> Function(Uri) _open;
  Object? _writing;

  // Sharing the registered callback host keeps both mobile platforms in sync.
  // This path never exchanges a code or installs a new login. Auth attaches
  // the identity on the server, and the screen refreshes on resume.
  static const callback = 'io.citymate.app://login-callback/linked';

  Future<T> _run<T>(
    String id,
    Future<T> Function(_Snapshot data, void Function() check) work, {
    bool write = false,
  }) async {
    final key = _session().sessionKey;
    void check() {
      final auth = _session();
      if (auth.user?.id != id ||
          !identical(auth.sessionKey, key) ||
          auth.needsRegistration ||
          auth.requiresPasswordReset ||
          _client.auth.currentUser?.id != id) {
        throw AccountLinkFailure.denied;
      }
    }

    check();
    if (write && identical(key, _writing)) throw AccountLinkFailure.limited;
    if (write) _writing = key;
    try {
      final data = await _snapshot(id).timeout(const Duration(seconds: 12));
      check();
      final value = await work(data, check);
      check();
      return value;
    } on AccountLinkFailure {
      rethrow;
    } on sb.AuthRetryableFetchException {
      throw AccountLinkFailure.network;
    } on sb.AuthException catch (error) {
      throw switch (error.code) {
        'manual_linking_disabled' ||
        'provider_disabled' ||
        'oauth_provider_not_supported' => AccountLinkFailure.disabled,
        'identity_already_exists' ||
        'identity_not_found' ||
        'email_exists' => AccountLinkFailure.conflict,
        'single_identity_not_deletable' ||
        'email_conflict_identity_not_deletable' ||
        'last_identity' => AccountLinkFailure.protected,
        'session_not_found' || 'bad_jwt' => AccountLinkFailure.denied,
        'over_request_rate_limit' => AccountLinkFailure.limited,
        _ => AccountLinkFailure.unavailable,
      };
    } on Object catch (error) {
      throw switch (error) {
        IOException() || TimeoutException() => AccountLinkFailure.network,
        _ => AccountLinkFailure.unavailable,
      };
    } finally {
      if (write && identical(key, _writing)) _writing = null;
    }
  }

  Future<_Snapshot> _snapshot(String id) async {
    final auth = _client.auth;
    final user = (await auth.getUser()).user;
    if (user == null || user.id != id) throw AccountLinkFailure.denied;
    final identities = user.identities ?? [];
    if (identities.any((i) => i.userId != id)) throw AccountLinkFailure.denied;
    final enabled = await enabledProviders(_url, auth.headers['apikey']!);
    bool usable(sb.UserIdentity item) {
      if (!enabled.contains(item.provider)) return false;
      return switch (item.provider) {
        'email' =>
          user.emailConfirmedAt != null &&
              (user.email?.isNotEmpty ?? false) &&
              item.identityData?['email'] == user.email,
        'phone' =>
          user.phoneConfirmedAt != null && (user.phone?.isNotEmpty ?? false),
        'google' || 'apple' => item.identityId.isNotEmpty,
        _ => false,
      };
    }

    final methods = <AccountMethod>[];
    for (final provider in SocialProvider.values) {
      final matches = identities.where((i) => i.provider == provider.name);
      final available = enabled.contains(provider.name);
      if (matches.isEmpty) {
        methods.add(AccountMethod(provider: provider, available: available));
      }
      for (final item in matches) {
        final email = item.identityData?['email'];
        methods.add(
          AccountMethod(
            provider: provider,
            identityId: item.identityId,
            email: email is String ? email : null,
            available: available,
            canUnlink:
                item.identityId.isNotEmpty &&
                identities.any(
                  (other) =>
                      other.identityId != item.identityId && usable(other),
                ),
          ),
        );
      }
    }
    return (identities: identities, methods: methods);
  }

  @override
  Future<List<AccountMethod>> read(String userId) =>
      _run(userId, (data, _) async => data.methods);

  @override
  Future<void> link(String userId, SocialProvider provider) =>
      _run(userId, (data, check) async {
        final method = data.methods.firstWhere((m) => m.provider == provider);
        if (method.linked) throw AccountLinkFailure.conflict;
        if (!method.available) throw AccountLinkFailure.disabled;
        final google = provider == SocialProvider.google;
        final response = await _client.auth
            .getLinkIdentityUrl(
              google ? sb.OAuthProvider.google : sb.OAuthProvider.apple,
              redirectTo: callback,
            )
            .timeout(const Duration(seconds: 12));
        check();
        final uri = Uri.parse(response.url);
        final host = google ? 'accounts.google.com' : 'appleid.apple.com';
        if (uri.scheme != 'https' ||
            uri.host != host ||
            uri.userInfo.isNotEmpty ||
            uri.port != 443 ||
            !await _open(uri)) {
          throw AccountLinkFailure.unavailable;
        }
      }, write: true);

  @override
  Future<void> unlink(String userId, AccountMethod method) =>
      _run(userId, (data, _) async {
        // Re-evaluate the exact identity and the remaining login methods after
        // confirmation. Never use the stale row's canUnlink as authorization.
        final fresh = data.methods
            .where(
              (m) =>
                  m.linked &&
                  m.provider == method.provider &&
                  m.identityId == method.identityId,
            )
            .singleOrNull;
        if (fresh == null) throw AccountLinkFailure.conflict;
        if (!fresh.canUnlink) throw AccountLinkFailure.protected;
        final identity = data.identities.singleWhere(
          (i) => i.identityId == fresh.identityId,
        );
        await _client.auth
            .unlinkIdentity(identity)
            .timeout(const Duration(seconds: 12));
      }, write: true);
}

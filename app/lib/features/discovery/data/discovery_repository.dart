import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

final discoveryRepositoryProvider = Provider<DiscoveryRepository?>(
  (ref) => null,
);

enum BlockKind { place, user }

typedef PublishedPlace = ({
  String id,
  String name,
  String address,
  double latitude,
  double longitude,
});
typedef PublishedReview = ({
  String id,
  String author,
  String body,
  bool canBlock,
});
typedef BlockedItem = ({String id, BlockKind kind, String label});

/// A user block refers to the supporting public review. A removal refers
/// exclusively to the private block id. No profile identifier crosses the API.
enum BlockAction { place, author, remove }

abstract interface class DiscoveryRepository {
  Future<List<PublishedPlace>> places(
    AuthState session,
    String city,
    String query,
    int offset,
  );
  Future<List<PublishedReview>> reviews(
    AuthState session,
    String placeId,
    int offset,
  );
  Future<List<BlockedItem>> blocks(AuthState session, int offset);
  Future<bool> change(AuthState session, BlockAction action, String id);
}

bool canReadPublications(AuthState session) =>
    session.isResolved &&
    !session.requiresPasswordReset &&
    !session.requiresSecondFactor &&
    !session.needsRegistration;

class SupabaseDiscoveryRepository implements DiscoveryRepository {
  SupabaseDiscoveryRepository(this._client, this._current);
  final sb.SupabaseClient _client;
  final AuthState Function() _current;

  void _check(AuthState session, {required bool guestAllowed}) {
    final now = _current();
    if (!canReadPublications(now) ||
        (!guestAllowed && now is AuthGuest) ||
        !identical(now.sessionKey, session.sessionKey) ||
        now.user?.id != session.user?.id ||
        now.user?.id != _client.auth.currentUser?.id) {
      throw StateError('Inactive account');
    }
  }

  Future<T> _call<T>(
    AuthState session,
    String name,
    Map<String, dynamic> params, {
    bool guestAllowed = false,
  }) async {
    _check(session, guestAllowed: guestAllowed);
    final signedIn = _client.auth.currentSession;
    final request = _client.rpc<T>(name, params: params);
    // Bind a signed-in operation to the session which opened the page.
    final result =
        await (signedIn == null
                ? request
                : request.setHeader(
                    'Authorization',
                    'Bearer ${signedIn.accessToken}',
                  ))
            .timeout(const Duration(seconds: 12));
    _check(session, guestAllowed: guestAllowed);
    return result;
  }

  @override
  Future<List<PublishedPlace>> places(
    AuthState session,
    String city,
    String query,
    int offset,
  ) async {
    final rows = await _call<List<Map<String, dynamic>>>(
      session,
      'list_city_places',
      {
        'p_city': city,
        'p_offset': offset,
        'p_query': query,
      },
      guestAllowed: true,
    );
    return [
      for (final row in rows)
        (
          id: row['place_id'] as String,
          name: row['name'] as String,
          address: row['address'] as String,
          latitude: (row['latitude'] as num).toDouble(),
          longitude: (row['longitude'] as num).toDouble(),
        ),
    ];
  }

  @override
  Future<List<PublishedReview>> reviews(
    AuthState session,
    String placeId,
    int offset,
  ) async {
    final rows = await _call<List<Map<String, dynamic>>>(
      session,
      'list_place_reviews',
      {
        'p_place_id': placeId,
        'p_offset': offset,
      },
      guestAllowed: true,
    );
    return [
      for (final row in rows)
        (
          id: row['review_id'] as String,
          author: row['author_label'] as String,
          body: row['body'] as String,
          canBlock: row['can_block'] as bool,
        ),
    ];
  }

  @override
  Future<List<BlockedItem>> blocks(AuthState session, int offset) async {
    final rows = await _call<List<Map<String, dynamic>>>(
      session,
      'list_own_blocks',
      {'p_offset': offset},
    );
    return [
      for (final row in rows)
        (
          id: row['block_id'] as String,
          kind: BlockKind.values.byName(row['kind'] as String),
          label: row['label'] as String,
        ),
    ];
  }

  @override
  Future<bool> change(AuthState session, BlockAction action, String id) {
    final (method, key) = switch (action) {
      BlockAction.place => ('block_place', 'p_place_id'),
      BlockAction.author => ('block_review_author', 'p_review_id'),
      BlockAction.remove => ('remove_own_block', 'p_block_id'),
    };
    return _call<bool>(session, method, {key: id});
  }
}

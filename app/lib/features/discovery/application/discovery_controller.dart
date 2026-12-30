import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/discovery/data/discovery_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show AsyncNotifierProviderFamily;

export 'package:citymate/features/discovery/data/discovery_repository.dart'
    show
        BlockAction,
        BlockKind,
        BlockedItem,
        PublishedPlace,
        PublishedReview,
        canReadPublications;

typedef PlaceSearch = ({String city, String query});

class PageSlice<T> {
  const PageSlice(
    this.items, {
    this.hasMore = false,
    this.busy = false,
    this.retry = false,
  });
  final List<T> items;
  final bool hasMore;
  final bool busy;
  final bool retry;
}

/// Account, city and query changes must clear the preceding page, even on
/// a second login to the same account. Pagination failures keep loaded rows.
class DiscoveryFeed<T> extends AsyncNotifier<PageSlice<T>> {
  DiscoveryFeed(this._fetch);
  final Future<List<T>> Function(DiscoveryRepository, AuthState, int) _fetch;
  int _revision = 0;
  static const _pageSize = 20;

  @override
  FutureOr<PageSlice<T>> build() {
    _revision++;
    final repository = ref.watch(discoveryRepositoryProvider);
    if (repository == null) return PageSlice<T>([]);
    final session = ref.watch(authControllerProvider);
    if (!canReadPublications(session)) return PageSlice<T>([]);
    return _fetch(
      repository,
      session,
      0,
    ).then((rows) => PageSlice(rows, hasMore: rows.length == _pageSize));
  }

  Future<void> more() async {
    final page = state.asData?.value;
    if (page == null || page.busy || !page.hasMore) return;
    final revision = _revision;
    final session = ref.read(authControllerProvider);
    final repo = ref.read(discoveryRepositoryProvider)!;
    state = AsyncData(PageSlice(page.items, busy: true, hasMore: true));
    try {
      final rows = await _fetch(repo, session, page.items.length);
      if (!ref.mounted || revision != _revision) return;
      state = AsyncData(
        PageSlice([...page.items, ...rows], hasMore: rows.length == _pageSize),
      );
    } on Object {
      if (ref.mounted && revision == _revision) {
        state = AsyncData(PageSlice(page.items, hasMore: true, retry: true));
      }
    }
  }
}

typedef DiscoveryFeedFamily<T, K> =
    AsyncNotifierProviderFamily<DiscoveryFeed<T>, PageSlice<T>, K>;

final DiscoveryFeedFamily<PublishedPlace, PlaceSearch> cityPlacesProvider =
    AsyncNotifierProvider.autoDispose.family<
      DiscoveryFeed<PublishedPlace>,
      PageSlice<PublishedPlace>,
      PlaceSearch
    >(
      (filter) => DiscoveryFeed(
        (repo, session, offset) =>
            repo.places(session, filter.city, filter.query, offset),
      ),
    );
final DiscoveryFeedFamily<PublishedReview, String>
placeReviewsProvider = AsyncNotifierProvider.autoDispose
    .family<DiscoveryFeed<PublishedReview>, PageSlice<PublishedReview>, String>(
      (placeId) => DiscoveryFeed(
        (repo, session, offset) => repo.reviews(session, placeId, offset),
      ),
    );
final AsyncNotifierProvider<DiscoveryFeed<BlockedItem>, PageSlice<BlockedItem>>
ownBlocksProvider =
    AsyncNotifierProvider.autoDispose<
      DiscoveryFeed<BlockedItem>,
      PageSlice<BlockedItem>
    >(
      () => DiscoveryFeed(
        (repo, session, offset) => repo.blocks(session, offset),
      ),
    );

enum BlockResult { saved, changed, failed, busy }

final blockControllerProvider = NotifierProvider<BlockController, bool>(
  BlockController.new,
);

/// Never carry an open confirmation or its result across sign-ins.
class BlockController extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(authControllerProvider.select((value) => value.sessionKey));
    return false;
  }

  Future<BlockResult> change(
    BlockAction action,
    String id,
    Object sessionKey,
  ) async {
    final session = ref.read(authControllerProvider);
    if (!identical(session.sessionKey, sessionKey) ||
        !session.isAuthenticated ||
        !canReadPublications(session)) {
      return BlockResult.changed;
    }
    if (state) return BlockResult.busy;
    final repo = ref.read(discoveryRepositoryProvider);
    if (repo == null) return BlockResult.failed;
    state = true;
    try {
      final saved = await repo.change(session, action, id);
      if (!_current(sessionKey)) return BlockResult.changed;
      // A missing target can also mean another device already changed it.
      _reload();
      return saved ? BlockResult.saved : BlockResult.changed;
    } on Object {
      if (!_current(sessionKey)) return BlockResult.changed;
      // A server can commit a write even if the response is lost.
      _reload();
      return BlockResult.failed;
    } finally {
      if (_current(sessionKey)) state = false;
    }
  }

  bool _current(Object key) =>
      ref.mounted &&
      identical(ref.read(authControllerProvider).sessionKey, key);

  void _reload() {
    ref
      ..invalidate(ownBlocksProvider)
      ..invalidate(placeReviewsProvider)
      ..invalidate(cityPlacesProvider);
  }
}

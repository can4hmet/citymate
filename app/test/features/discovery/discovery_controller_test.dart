import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/discovery/application/discovery_controller.dart';
import 'package:citymate/features/discovery/data/discovery_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const PublishedPlace _place = (
  id: 'visible',
  name: 'Yayın',
  address: 'Mersin',
  latitude: 36.8,
  longitude: 34.6,
);
const PublishedReview _review = (
  id: 'published',
  author: 'Yazar',
  body: 'Deneme',
  canBlock: true,
);

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.guest();

  void login({bool challenge = false}) {
    state = AuthState.authenticated(
      const AppUser(
        id: 'owner',
        displayName: 'Test',
        accountType: AccountType.user,
        isEmailConfirmed: true,
      ),
      sessionKey: Object(),
      registration: RegistrationStatus.accepted,
      requiresSecondFactor: challenge,
    );
  }
}

class _Store implements DiscoveryRepository {
  bool hidden = false;
  bool muted = false;
  bool offline = false;
  int writes = 0;
  int reads = 0;
  Completer<bool>? pending;
  final offsets = <int>[];

  @override
  Future<List<PublishedPlace>> places(
    AuthState session,
    String city,
    String query,
    int offset,
  ) async {
    reads++;
    return hidden || !_place.name.contains(query) ? [] : [_place];
  }

  @override
  Future<List<PublishedReview>> reviews(
    AuthState session,
    String placeId,
    int offset,
  ) async => hidden || muted ? [] : [_review];
  @override
  Future<List<BlockedItem>> blocks(AuthState session, int offset) async {
    offsets.add(offset);
    if (offline) throw StateError('private');
    return [
      for (var i = offset; i < offset + 20 && i < 23; i++)
        (id: '$i', kind: BlockKind.place, label: 'Yer $i'),
    ];
  }

  @override
  Future<bool> change(AuthState session, BlockAction action, String id) async {
    writes++;
    if (pending != null) return pending!.future;
    if (offline) throw StateError('private');
    switch (action) {
      case BlockAction.place:
        hidden = true;
      case BlockAction.author:
        muted = true;
      case BlockAction.remove:
        hidden = muted = false;
    }
    return true;
  }
}

void main() {
  final places = cityPlacesProvider((city: 'mersin', query: ''));
  final reviews = placeReviewsProvider(_place.id);
  late ProviderContainer container;
  late _Auth auth;
  late _Store store;
  late BlockController blocks;
  Object key() => container.read(authControllerProvider).sessionKey;

  setUp(() {
    auth = _Auth();
    store = _Store();
    container = ProviderContainer.test(
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        discoveryRepositoryProvider.overrideWithValue(store),
      ],
    );
    blocks = container.read(blockControllerProvider.notifier);
    container
      ..listen(places, (_, _) {})
      ..listen(reviews, (_, _) {});
  });

  test('Visitors can read publications but cannot create blocks', () async {
    expect((await container.read(places.future)).items, [_place]);
    expect(
      await blocks.change(BlockAction.place, _place.id, key()),
      BlockResult.changed,
    );
    auth.login(challenge: true);
    expect((await container.read(places.future)).items, isEmpty);
    expect(
      await blocks.change(BlockAction.author, _review.id, key()),
      BlockResult.changed,
    );
    expect(store.writes, 0);
  });
  test(
    'A writer block refreshes reviews, a place block also refreshes the map and search',
    () async {
      auth.login();
      final search = cityPlacesProvider((city: 'mersin', query: 'Yay'));
      container.listen(search, (_, _) {});
      expect((await container.read(places.future)).items, [_place]);
      expect((await container.read(search.future)).items, [_place]);
      expect((await container.read(reviews.future)).items, [_review]);
      expect(
        await blocks.change(BlockAction.author, _review.id, key()),
        BlockResult.saved,
      );
      expect((await container.read(reviews.future)).items, isEmpty);
      expect((await container.read(places.future)).items, [_place]);
      expect(
        await blocks.change(BlockAction.place, _place.id, key()),
        BlockResult.saved,
      );
      expect((await container.read(places.future)).items, isEmpty);
      expect((await container.read(search.future)).items, isEmpty);
      expect(
        await blocks.change(BlockAction.remove, 'block', key()),
        BlockResult.saved,
      );
      expect((await container.read(places.future)).items, [_place]);
      expect((await container.read(reviews.future)).items, [_review]);
    },
  );
  test('New sessions invalidate confirmations and pending responses', () async {
    auth.login();
    final old = key();
    auth.login();
    expect(
      await blocks.change(BlockAction.remove, 'block', old),
      BlockResult.changed,
    );
    expect(store.writes, 0);
    store.pending = Completer<bool>();
    final result = blocks.change(BlockAction.place, _place.id, key());
    expect(
      await blocks.change(BlockAction.place, _place.id, key()),
      BlockResult.busy,
    );
    auth.login();
    store.pending!.complete(true);
    expect(await result, BlockResult.changed);
    expect(container.read(blockControllerProvider), isFalse);
    expect(store.writes, 1);
  });
  test(
    'Pagination failure preserves earlier rows and retries the same page',
    () async {
      auth.login();
      container.listen(ownBlocksProvider, (_, _) {});
      final page = await container.read(ownBlocksProvider.future);
      expect(page.items, hasLength(20));
      final pager = container.read(ownBlocksProvider.notifier);
      store.offline = true;
      await pager.more();
      final failed = container.read(ownBlocksProvider).requireValue;
      expect(failed.retry, isTrue);
      expect(failed.items, page.items);
      store.offline = false;
      await pager.more();
      final next = container.read(ownBlocksProvider).requireValue;
      expect(next.items, hasLength(23));
      expect(next.hasMore, isFalse);
      expect(store.offsets, [0, 20, 20]);
    },
  );
  test('A failed mutation is never reported as saved', () async {
    auth.login();
    store.offline = true;
    expect(
      await blocks.change(BlockAction.place, _place.id, key()),
      BlockResult.failed,
    );
    expect(container.read(blockControllerProvider), isFalse);
    expect((await container.read(places.future)).items, [_place]);
  });
}

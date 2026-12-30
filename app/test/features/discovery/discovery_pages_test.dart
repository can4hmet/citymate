import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/discovery/data/discovery_repository.dart';
import 'package:citymate/features/discovery/presentation/blocked_page.dart';
import 'package:citymate/features/discovery/presentation/place_page.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const PublishedPlace _place = (
  id: 'place-id',
  name: 'Yayın',
  address: 'Yenişehir, Mersin',
  latitude: 36.8,
  longitude: 34.6,
);
const PublishedReview _review = (
  id: 'review-id',
  author: 'Yazar',
  body: 'Yayımlanan yorum',
  canBlock: true,
);
const PublishedReview _own = (
  id: 'own',
  author: 'Kendi adım',
  body: 'Kendi yorumum',
  canBlock: false,
);
const BlockedItem _block = (
  id: 'block-id',
  kind: BlockKind.user,
  label: 'Engellenen kişi',
);

AuthState _session({bool challenge = false}) => AuthState.authenticated(
  const AppUser(
    id: 'same',
    displayName: 'Ada',
    accountType: AccountType.user,
    isEmailConfirmed: true,
  ),
  sessionKey: Object(),
  registration: RegistrationStatus.accepted,
  requiresSecondFactor: challenge,
);

class _Auth extends AuthController {
  _Auth(this.initial);
  final AuthState initial;
  @override
  AuthState build() => initial;
  void login({bool challenge = false}) =>
      state = _session(challenge: challenge);
}

class _Store implements DiscoveryRepository {
  final queries = <String>[];
  final offsets = <int>[];
  final writes = <(BlockAction, String)>[];
  final blocked = <BlockedItem>[_block];
  final comments = <PublishedReview>[_own, _review];
  bool hidden = false;
  bool offline = false;
  bool failWrite = false;
  Completer<List<PublishedPlace>>? pending;
  Completer<List<BlockedItem>>? nextAccount;
  Completer<bool>? save;

  @override
  Future<List<PublishedPlace>> places(
    AuthState session,
    String city,
    String query,
    int offset,
  ) async {
    queries.add('$city/$query');
    if (query == 'ilk') return pending!.future;
    return hidden || !_place.name.contains(query) ? [] : [_place];
  }

  @override
  Future<List<PublishedReview>> reviews(
    AuthState session,
    String placeId,
    int offset,
  ) async {
    if (offline) throw StateError('internal');
    return List.of(comments);
  }

  @override
  Future<List<BlockedItem>> blocks(AuthState session, int offset) async {
    offsets.add(offset);
    if (offline) throw StateError('internal');
    if (nextAccount != null) return nextAccount!.future;
    return blocked.skip(offset).take(20).toList();
  }

  @override
  Future<bool> change(AuthState session, BlockAction action, String id) async {
    writes.add((action, id));
    if (failWrite) throw StateError('internal');
    if (save != null) return save!.future;
    switch (action) {
      case BlockAction.place:
        hidden = true;
      case BlockAction.author:
        comments.removeWhere((item) => item.id == id);
      case BlockAction.remove:
        blocked.removeWhere((item) => item.id == id);
    }
    return true;
  }
}

void main() {
  late _Auth auth;
  late _Store store;
  const list = HospitalListPage(city: 'mersin');
  final place = find.text(_place.name);
  final author = find.byTooltip('Yazar adlı yazarı engelle');
  final hide = find.text('İşletmeyi engelle');
  final confirm = find.text('Engelle');
  final remove = find.text('Engeli kaldır');
  final retry = find.text('Tekrar dene');
  final search = find.byType(TextField);

  setUp(() {
    store = _Store();
    EditableText.debugDeterministicCursor = true;
    addTearDown(() => EditableText.debugDeterministicCursor = false);
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    bool guest = false,
    bool small = false,
  }) async {
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    auth = _Auth(guest ? const AuthState.guest() : _session());
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authControllerProvider.overrideWith(() => auth),
          discoveryRepositoryProvider.overrideWithValue(store),
        ],
        child: MaterialApp(
          theme: small ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 1.8 : 1),
              disableAnimations: small,
            ),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    if (target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'server search debounces, clears stale results and ignores late replies',
    (tester) async {
      await show(tester, list);
      expect(store.queries, ['mersin/']);
      final first = store.pending = Completer<List<PublishedPlace>>();
      await tester.enterText(search, 'ilk');
      await tester.pump();
      expect(place, findsNothing);
      expect(store.queries, ['mersin/']);
      await tester.pump(const Duration(milliseconds: 310));
      expect(store.queries.last, 'mersin/ilk');
      await tester.enterText(search, ' yok ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(store.queries.last, 'mersin/yok');
      first.complete([_place]);
      await tester.pumpAndSettle();
      expect(place, findsNothing);
      expect(find.text('Hastane bulunamadı.'), findsOneWidget);
      await tap(tester, find.byTooltip('Aramayı temizle'));
      expect(place, findsOneWidget);
      expect(find.text(_place.address), findsOneWidget);
    },
  );

  testWidgets('guests read the published content with no mutation controls', (
    tester,
  ) async {
    await show(tester, list, guest: true);
    await tap(tester, place);
    expect(find.byType(PlacePage), findsOneWidget);
    expect(find.text(_review.body), findsOneWidget);
    expect(author, findsNothing);
    expect(hide, findsNothing);
    expect(store.writes, isEmpty);
  });

  testWidgets(
    'only eligible authors can be blocked, then place block returns to filtered list',
    (tester) async {
      await show(tester, list);
      await tap(tester, place);
      expect(author, findsOneWidget);
      expect(find.text('Yazarı engelle'), findsNothing);
      expect(find.byTooltip('Kendi adım adlı yazarı engelle'), findsNothing);
      expect(tester.getSize(author), const Size.square(44));
      await tap(tester, author);
      await tap(tester, find.text('Vazgeç'));
      expect(store.writes, isEmpty);
      await tap(tester, author);
      await tap(tester, confirm);
      expect(store.writes, [(BlockAction.author, _review.id)]);
      expect(find.text(_review.body), findsNothing);
      expect(find.text(_own.body), findsOneWidget);
      await tap(tester, hide);
      await tap(tester, confirm);
      expect(store.writes.last, (BlockAction.place, _place.id));
      expect(find.byType(PlacePage), findsNothing);
      expect(place, findsNothing);
      expect(store.queries.length, greaterThan(1));
    },
  );

  testWidgets('a place blocked on another device closes the stale card', (
    tester,
  ) async {
    await show(tester, list);
    await tap(tester, place);
    await tap(tester, hide);
    store
      ..hidden = true
      ..save = (Completer<bool>()..complete(false));
    await tap(tester, confirm);
    expect(find.byType(PlacePage), findsNothing);
    expect(place, findsNothing);
    expect(find.text('İşletme engellendi.'), findsNothing);
    expect(find.text('Hastane bulunamadı.'), findsOneWidget);
  });

  testWidgets('failure is safe to retry and does not claim a block', (
    tester,
  ) async {
    store.comments.clear();
    await show(tester, list);
    await tap(tester, place);
    expect(find.text('Henüz yayımlanmış yorum yok.'), findsOneWidget);
    store.failWrite = true;
    await tap(tester, hide);
    await tap(tester, confirm);
    expect(find.textContaining('doğrulanamadı'), findsOneWidget);
    expect(find.textContaining('internal'), findsNothing);
    expect(find.text('İşletme engellendi.'), findsNothing);
    expect(store.writes.length, 1);
  });

  testWidgets('guest blocks are not loaded, authentication is offered', (
    tester,
  ) async {
    await show(tester, const BlockedPage(), guest: true);
    expect(find.text('Giriş yapın'), findsOneWidget);
    expect(store.offsets, isEmpty);
    expect(remove, findsNothing);
  });

  testWidgets(
    'privacy page opens the list, cancel and remove on a narrow dark display',
    (tester) async {
      await show(
        tester,
        const PreferencePage(section: Preference.privacy),
        small: true,
      );
      await tap(tester, find.text('Engellenenler'));
      expect(find.byType(BlockedPage), findsOneWidget);
      expect(find.text(_block.label), findsOneWidget);
      await tap(tester, remove);
      await tap(tester, find.text('Vazgeç'));
      expect(store.writes, isEmpty);
      await tap(tester, remove);
      await tap(tester, find.text('Kaldır'));
      expect(store.writes, [(BlockAction.remove, _block.id)]);
      expect(
        find.text('Henüz engellediğin bir kullanıcı veya işletme yok.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'offline read and pagination retry do not replay writes or lose loaded rows',
    (tester) async {
      store.blocked.addAll([
        for (var i = 0; i < 20; i++)
          (id: 'id$i', label: 'Hastane $i', kind: BlockKind.place),
      ]);
      store.offline = true;
      await show(tester, const BlockedPage());
      expect(find.textContaining('internal'), findsNothing);
      store.offline = false;
      await tap(tester, retry);
      expect(find.text('Hastane 19'), findsNothing);
      store.offline = true;
      await tap(tester, find.text('Daha fazla göster'));
      expect(find.text(_block.label), findsOneWidget);
      store.offline = false;
      await tap(tester, retry);
      expect(find.text('Hastane 19'), findsOneWidget);
      expect(store.offsets, [0, 0, 20, 20]);
      expect(store.writes, isEmpty);
    },
  );

  testWidgets(
    'same-account re-login clears private rows and closes stale confirmation',
    (tester) async {
      await show(tester, const BlockedPage());
      await tap(tester, remove);
      final next = store.nextAccount = Completer<List<BlockedItem>>();
      auth.login();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(_block.label), findsNothing);
      expect(store.writes, isEmpty);
      next.complete([]);
      await tester.pumpAndSettle();
      auth.login(challenge: true);
      await tester.pumpAndSettle();
      expect(store.offsets.length, 2);
      expect(remove, findsNothing);
    },
  );

  testWidgets(
    'late write cannot cross a new session and repeated taps do not duplicate it',
    (tester) async {
      await show(tester, list, small: true);
      await tap(tester, place);
      await tap(tester, author);
      final hold = store.save = Completer<bool>();
      final point = tester.getCenter(confirm);
      await tester.tap(confirm);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(store.writes, [(BlockAction.author, _review.id)]);
      auth.login();
      await tester.pumpAndSettle();
      hold.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(PlacePage), findsNothing);
      expect(find.text('Yazar engellendi.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'switching sessions clears the search, disabled states cannot publish actions',
    (tester) async {
      await show(tester, list);
      await tester.enterText(search, 'kişisel');
      await tester.pump();
      auth.login();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 310));
      expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      expect(store.queries, isNot(contains('mersin/kişisel')));
      auth.login(challenge: true);
      await tester.pumpAndSettle();
      expect(place, findsNothing);
      expect(search, findsNothing);
    },
  );
  testWidgets(
    'oversize Unicode searches are rejected before contacting the server',
    (tester) async {
      await show(tester, list, small: true);
      await tester.enterText(search, List.filled(51, 'i\u0307').join());
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('En fazla 100 karakter gir.'), findsOneWidget);
      expect(store.queries, ['mersin/']);
      await tap(tester, find.byTooltip('Aramayı temizle'));
      expect(place, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a tap from a stale block row cannot open a dialog under a new login',
    (tester) async {
      await show(tester, const BlockedPage());
      final row = tester.widget<SettingsRow>(
        find.ancestor(of: remove, matching: find.byType(SettingsRow)),
      );
      auth.login();
      row.onTap!();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(store.writes, isEmpty);
    },
  );

  testWidgets(
    'long reviews remain readable with a separately accessible action',
    (tester) async {
      final body = List.filled(100, 'Uzun yorum.').join(' ');
      store.comments.add((
        id: 'long',
        author: 'Yeni yazar',
        body: body,
        canBlock: true,
      ));
      await show(tester, list, small: true);
      await tap(tester, place);
      expect(find.text(body), findsOneWidget);
      const label = 'Yeni yazar adlı yazarı engelle';
      final action = find.byTooltip(label);
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(action),
        containsSemantics(tooltip: label, isButton: true, hasTapAction: true),
      );
      await tap(tester, action);
      expect(find.textContaining('Yeni yazar'), findsWidgets);
      await tap(tester, find.text('Vazgeç'));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'a place captured before sign-in cannot survive the first frame',
    (tester) async {
      await show(tester, const PlacePage(place: _place, sessionKey: Object()));
      expect(place, findsNothing);
      expect(find.text(_review.body), findsNothing);
      expect(hide, findsNothing);
    },
  );
}

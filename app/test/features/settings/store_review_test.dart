import 'dart:async';

import 'package:citymate/features/settings/data/store_review.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  const package = 'com.citymate.citymate';
  const apple = '1234567890';
  late List<(Uri, LaunchMode)> attempts;
  late Future<bool> Function(Uri, LaunchMode) handler;

  setUp(() {
    attempts = [];
    handler = (_, _) async => true;
  });

  StoreReview? target(
    TargetPlatform platform,
    String id, {
    String app = package,
  }) => StoreReview.forListing(
    platform: platform,
    applicationId: app,
    storeId: id,
    launch: (uri, mode) {
      attempts.add((uri, mode));
      return handler(uri, mode);
    },
  );

  test(
    'no target for mismatched builds, foreign IDs, URLs or unsupported platforms',
    () {
      for (final id in [
        '',
        ' ',
        'other.citymate',
        'https://example.com',
        '$package\n',
        '$package&referrer=bad',
      ]) {
        expect(target(TargetPlatform.android, id), isNull);
      }
      for (final id in [
        '',
        '0',
        '01',
        'id$apple',
        '$apple\n',
        '$apple?x=1',
        ' $apple',
        '9' * 22,
        'https://example.com',
      ]) {
        expect(target(TargetPlatform.iOS, id), isNull);
      }
      expect(target(TargetPlatform.iOS, apple, app: 'other.app'), isNull);
      expect(target(TargetPlatform.android, package, app: 'other.app'), isNull);
      expect(target(TargetPlatform.linux, package), isNull);
      expect(attempts, isEmpty);
    },
  );

  for (final (platform, id, store, url) in [
    (
      TargetPlatform.android,
      package,
      'Google Play',
      'https://play.google.com/store/apps/details?id=$package',
    ),
    (
      TargetPlatform.iOS,
      apple,
      'App Store',
      'https://apps.apple.com/app/id$apple?action=write-review',
    ),
  ]) {
    test(
      '$store opens only its exact listing, no second launch on return',
      () async {
        final review = target(platform, id)!;
        expect(review.storeName, store);
        expect(await review.open(), isTrue);
        expect(attempts, [
          (Uri.parse(url), LaunchMode.externalNonBrowserApplication),
        ]);
      },
    );
    test(
      '$store without a native handler uses the same HTTPS address',
      () async {
        handler = (_, mode) async => mode == LaunchMode.externalApplication;
        expect(await target(platform, id)!.open(), isTrue);
        expect(attempts, [
          (Uri.parse(url), LaunchMode.externalNonBrowserApplication),
          (Uri.parse(url), LaunchMode.externalApplication),
        ]);
      },
    );
  }

  test(
    'Android reports the missing Play handler as ACTIVITY_NOT_FOUND',
    () async {
      handler = (_, mode) async {
        if (mode == LaunchMode.externalNonBrowserApplication) {
          throw PlatformException(code: 'ACTIVITY_NOT_FOUND');
        }
        return true;
      };
      expect(await target(TargetPlatform.android, package)!.open(), isTrue);
      expect(attempts, hasLength(2));
      expect(attempts.last, (
        attempts.first.$1,
        LaunchMode.externalApplication,
      ));
    },
  );

  test(
    'leaving the page or backgrounding cancels the browser fallback',
    () async {
      handler = (_, _) async => false;
      expect(
        await target(
          TargetPlatform.android,
          package,
        )!.open(allowFallback: () => false),
        isFalse,
      );
      expect(attempts, hasLength(1));
    },
  );

  testWidgets('no second window if a slow platform handler times out', (
    t,
  ) async {
    final delayed = Completer<bool>();
    handler = (_, _) => delayed.future;
    final result = target(TargetPlatform.iOS, apple)!.open();
    await t.pump(const Duration(seconds: 11));
    expect(await result, isFalse);
    delayed.complete(false);
    await t.pump();
    expect(attempts, hasLength(1));
  });

  test(
    'platform cancellation or ambiguous failure must not open a second window',
    () async {
      for (final error in <Exception>[
        PlatformException(code: 'cancelled'),
        TimeoutException('timeout'),
        MissingPluginException(),
      ]) {
        attempts.clear();
        handler = (_, _) async => throw error;
        expect(await target(TargetPlatform.iOS, apple)!.open(), isFalse);
        expect(attempts, hasLength(1));
      }
    },
  );

  test(
    'no browser or plugin can handle the link, later retry succeeds',
    () async {
      final review = target(TargetPlatform.android, package)!;
      handler = (_, mode) async {
        if (mode == LaunchMode.externalNonBrowserApplication) return false;
        throw MissingPluginException();
      };
      expect(await review.open(), isFalse);
      expect(attempts, hasLength(2));
      handler = (_, _) async => true;
      expect(await review.open(), isTrue);
      expect(attempts, hasLength(3));
    },
  );
}

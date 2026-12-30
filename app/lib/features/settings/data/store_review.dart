import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

// Release metadata is produced by tools/cloud/check_store_listing.py.
// An absent listing on one platform must not disable the other platform.
final storeReviewProvider = Provider<StoreReview?>((ref) {
  if (kIsWeb) return null;
  final platform = defaultTargetPlatform;
  final listing = switch (platform) {
    TargetPlatform.android => const String.fromEnvironment(
      'CITYMATE_PLAY_LISTING',
    ),
    TargetPlatform.iOS => const String.fromEnvironment(
      'CITYMATE_APP_STORE_LISTING',
    ),
    _ => '',
  };
  final parts = listing.split(':');
  if (parts.length != 2) return null;
  return StoreReview.forListing(
    platform: platform,
    applicationId: parts.first,
    storeId: parts.last,
  );
});

typedef StoreLauncher = Future<bool> Function(Uri uri, LaunchMode mode);

class StoreReview {
  StoreReview._(this.storeName, this._target, this._launch);

  static const _package = 'com.citymate.citymate';
  static final _appleId = RegExp(r'^[1-9][0-9]{0,18}$');

  final String storeName;
  final Uri _target;
  final StoreLauncher _launch;

  // Accept identifiers only. No host, path, scheme or query from build
  // metadata or user input ever reaches the launcher.
  static StoreReview? forListing({
    required TargetPlatform platform,
    required String applicationId,
    required String storeId,
    StoreLauncher? launch,
  }) {
    if (applicationId != _package) return null;
    final open = launch ?? (uri, mode) => launchUrl(uri, mode: mode);
    return switch (platform) {
      TargetPlatform.android when storeId == _package => StoreReview._(
        'Google Play',
        Uri.https('play.google.com', '/store/apps/details', {'id': _package}),
        open,
      ),
      TargetPlatform.iOS when _appleId.hasMatch(storeId) => StoreReview._(
        'App Store',
        Uri.https('apps.apple.com', '/app/id$storeId', {
          'action': 'write-review',
        }),
        open,
      ),
      _ => null,
    };
  }

  /// A successful handoff says nothing about submitting a rating.
  Future<bool> open({bool Function()? allowFallback}) async {
    const limit = Duration(seconds: 10);
    try {
      try {
        if (await _launch(
          _target,
          LaunchMode.externalNonBrowserApplication,
        ).timeout(limit)) {
          return true;
        }
      } on PlatformException catch (e) {
        // Android reports an absent handler as an exception, iOS as false.
        if (e.code != 'ACTIVITY_NOT_FOUND') return false;
      }
      if (!(allowFallback?.call() ?? true)) return false;
      return await _launch(
        _target,
        LaunchMode.externalApplication,
      ).timeout(limit);
    } on Object {
      // A cancellation or ambiguous outcome should never open another window.
      return false;
    }
  }
}

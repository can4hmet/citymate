import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/premium/data/premium_repository.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// No persisted rights or device clock comparisons. Refresh on return and
/// at the next known transition, including while the screen remains open.
final FutureProvider<PremiumAccess> premiumAccessProvider =
    FutureProvider.autoDispose<PremiumAccess>((
      ref,
    ) async {
      final session = ref.watch(authControllerProvider);
      if (!canReadPremium(session)) throw StateError('Active account required');
      final repository = ref.watch(premiumRepositoryProvider);
      final lifecycle = AppLifecycleListener(
        onResume: () => ref.invalidateSelf(),
      );
      Timer? transition;
      ref.onDispose(() {
        transition?.cancel();
        lifecycle.dispose();
      });

      // A response can cross a boundary in flight. Query once more in that
      // case instead of briefly presenting an out-of-date entitlement.
      for (var attempt = 0; attempt < 2; attempt++) {
        final elapsed = Stopwatch()..start();
        final access = await repository.load(session);
        if (!ref.mounted) throw StateError('Inactive account');
        // Losing the last listener and automatic disposal can be a frame
        // apart. Never arm a timer for the previous account in that gap.
        final now = ref.read(authControllerProvider);
        if (!canReadPremium(now) ||
            !identical(session.sessionKey, now.sessionKey)) {
          throw StateError('Inactive account');
        }
        final next = access.nextChange;
        if (next == null) return access;
        final until = next.difference(access.checkedAt) - elapsed.elapsed;
        if (until <= Duration.zero) continue;
        transition = Timer(until, () => ref.invalidateSelf());
        return access;
      }
      throw StateError('Stale Premium status');
    }, retry: (_, _) => null);

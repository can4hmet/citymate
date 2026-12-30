import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/premium/application/premium_access_provider.dart';
import 'package:citymate/features/premium/data/premium_repository.dart';
import 'package:citymate/features/premium/data/purchase_restore.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:citymate/features/settings/application/notification_controller.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RestorePurchasesSection extends ConsumerWidget {
  const RestorePurchasesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (!canReadPremium(session)) return const SizedBox.shrink();
    return _RestoreRow(session: session, key: ObjectKey(session.sessionKey));
  }
}

class _RestoreRow extends ConsumerStatefulWidget {
  const _RestoreRow({required this.session, super.key});

  final AuthState session;

  @override
  ConsumerState<_RestoreRow> createState() => _RestoreRowState();
}

class _RestoreRowState extends ConsumerState<_RestoreRow> {
  static const _unconfigured = 'Bu mağazada geri yükleme henüz kullanılamıyor.';
  static const _offline = 'Mağazaya ulaşılamadı. Tekrar denemek için dokun.';
  bool _working = false;
  RestoreResult? _result;

  bool get _current {
    if (!mounted) return false;
    final current = ref.read(authControllerProvider);
    return canReadPremium(current) &&
        identical(current.sessionKey, widget.session.sessionKey);
  }

  Future<void> _restore(RestoreOffer offer) async {
    if (_working || !_current || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final latest = ref.read(restoreOfferProvider);
    if (latest.isLoading || !identical(latest.asData?.value, offer)) return;

    setState(() {
      _working = true;
      _result = null;
    });
    final result = await ref
        .read(purchaseRestoreProvider)
        .restore(widget.session, offer);
    if (!_current) return;
    // A lost reply can still follow a change to the account.
    if (result == RestoreResult.restored ||
        result == RestoreResult.expired ||
        result == RestoreResult.revoked ||
        result == RestoreResult.unavailable) {
      ref
        ..invalidate(premiumAccessProvider)
        ..invalidate(notificationControllerProvider);
    }
    setState(() {
      _working = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) => ref
      .watch(restoreOfferProvider)
      .when(
        skipLoadingOnRefresh: false,
        skipLoadingOnReload: false,
        loading: () => _row('Mağaza kontrol ediliyor…'),
        error: (_, _) =>
            _row(_offline, onTap: () => ref.invalidate(restoreOfferProvider)),
        data: _ready,
      );

  Widget _ready(RestoreOffer? offer) {
    if (offer == null ||
        !identical(offer.sessionKey, widget.session.sessionKey)) {
      return _row(_unconfigured);
    }
    if (_working) return _row('Satın alımların kontrol ediliyor…');
    if (_result == RestoreResult.unsupported ||
        _result == RestoreResult.unconfigured) {
      return _row(_unconfigured);
    }
    // Store verification alone cannot confirm the account's current access.
    if (_result == RestoreResult.restored) {
      final membership = ref.watch(premiumAccessProvider);
      if (membership.isLoading) {
        return _row('Premium erişimin kontrol ediliyor…');
      }
      if (membership.asData?.value.status == PremiumStatus.active) {
        return _row('Premium erişimin geri yüklendi.');
      }
    }
    final message = switch (_result) {
      RestoreResult.restored =>
        'Premium erişimini doğrulayamadık. Tekrar denemek için dokun.',
      RestoreResult.expired => 'Mağazadaki aboneliğinin süresi dolmuş.',
      RestoreResult.revoked => 'Satın alma mağaza tarafından geri alınmış.',
      RestoreResult.mismatch => 'Satın alma bu CityMate hesabıyla eşleşmiyor.',
      RestoreResult.limited =>
        'Çok fazla deneme yaptın. Biraz sonra tekrar dene.',
      RestoreResult.denied =>
        'Satın alma doğrulanamadı. Mağaza hesabını kontrol et.',
      RestoreResult.notFound =>
        'Bu mağaza hesabında geri yüklenecek satın alma bulunamadı.',
      RestoreResult.cancelled => 'Geri yükleme iptal edildi.',
      RestoreResult.unavailable => _offline,
      RestoreResult.pending => 'Satın alma mağazada onay bekliyor.',
      RestoreResult.busy => 'Geri yükleme sürüyor. Biraz sonra tekrar dene.',
      _ => 'Satın aldığın mağaza hesabını kullan. Tekrar ücret alınmaz.',
    };
    return _row(message, onTap: () => _restore(offer));
  }

  Widget _row(String message, {VoidCallback? onTap}) => SettingsGroup(
    children: [
      Semantics(
        liveRegion: true,
        child: SettingsRow(
          label: 'Satın alımları geri yükle',
          subtitle: message,
          onTap: onTap,
        ),
      ),
    ],
  );
}

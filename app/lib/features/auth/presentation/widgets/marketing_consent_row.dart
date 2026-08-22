import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/feedback/app_skeleton.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one optional consent this app currently asks for, and the only
/// place it can be given or taken back.
///
/// §12 wants three things from it and each one shapes the code here:
///
/// * **Separate from the mandatory consents.** They are agreed to at
///   sign-up and are a condition of using the service at all; this is not,
///   so it is not on that form. It sits here on its own, under its own
///   heading, with nothing beside it that could be read as bundled.
/// * **Withdrawable as easily as it is given.** One switch, both ways, no
///   confirmation dialogue on the way out. A refusal that costs more taps
///   than the acceptance is not freely given.
/// * **Recorded against a document version.** The write goes to an
///   append-only ledger with [LegalDocuments.currentVersion] on it, so
///   "what did they agree to, and when" survives the text changing.
///
/// The value is read from the server rather than kept in local
/// preferences: the ledger is the record of truth and the same account can
/// be signed in on another device.
class MarketingConsentRow extends ConsumerStatefulWidget {
  const MarketingConsentRow({super.key});

  @override
  ConsumerState<MarketingConsentRow> createState() =>
      _MarketingConsentRowState();
}

class _MarketingConsentRowState extends ConsumerState<MarketingConsentRow> {
  /// Null while the current decision is still being read. The switch is
  /// skeletoned rather than shown off: showing "off" before the answer
  /// arrives states something about the account that may not be true.
  bool? _granted;

  /// Set when the read itself failed. A switch that cannot be trusted must
  /// not be operable, so the row says so and offers to try again.
  bool _unreadable = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _unreadable = false);
    try {
      final granted = await ref
          .read(authRepositoryProvider)
          .marketingConsentGranted();
      if (mounted) setState(() => _granted = granted);
    } on Object {
      if (mounted) setState(() => _unreadable = true);
    }
  }

  Future<void> _set(bool granted) async {
    final previous = _granted;
    // Moves immediately and rolls back if the write fails: a switch that
    // waits for a round trip before moving feels broken on a slow network,
    // and this one has nothing dangerous behind it.
    setState(() => _granted = granted);

    try {
      await ref
          .read(authRepositoryProvider)
          .setMarketingConsent(
            granted: granted,
            documentVersion: LegalDocuments.currentVersion,
          );
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => _granted = previous);
      _complain(authFailureMessage(failure));
    } on Object {
      if (!mounted) return;
      setState(() => _granted = previous);
      _complain('Tercihiniz kaydedilemedi. Lütfen tekrar deneyin.');
    }
  }

  void _complain(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final loading = _granted == null && !_unreadable;

    return Semantics(
      toggled: _granted ?? false,
      enabled: !loading && !_unreadable,
      label: 'Kampanya ve duyuru bildirimleri',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.hairline)),
        ),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Kampanya ve duyurular',
                    style: AppTextStyles.body.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _unreadable
                        ? 'Tercihiniz okunamadı.'
                        : 'İsteğe bağlı. Randevu, yorum ve nöbetçi eczane '
                              'bildirimleri bundan bağımsızdır.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _unreadable ? colors.error : colors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            if (_unreadable)
              TextButton(onPressed: _load, child: const Text('Tekrar dene'))
            else
              AppSkeleton(
                isLoading: loading,
                child: Switch(
                  value: _granted ?? false,
                  // Disabled only while the value is unknown. It stays
                  // usable during a save: the state has already moved, and
                  // locking it would strand anyone who changed their mind
                  // twice on a slow connection.
                  onChanged: loading ? null : _set,
                  activeThumbColor: colors.onBrand,
                  activeTrackColor: colors.brand,
                  inactiveThumbColor: colors.surface,
                  inactiveTrackColor: colors.surfaceMuted,
                  trackOutlineColor: WidgetStatePropertyAll(colors.border),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

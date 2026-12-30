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
  const MarketingConsentRow({super.key, this.withdrawalOnly = false});

  /// A pending account can withdraw an existing grant without accepting
  /// new mandatory terms, but cannot opt in here.
  final bool withdrawalOnly;

  @override
  ConsumerState<MarketingConsentRow> createState() =>
      _MarketingConsentRowState();
}

class _MarketingConsentRowState extends ConsumerState<MarketingConsentRow> {
  /// Null while the current decision is still being read. The switch is
  /// skeletoned rather than shown off: showing "off" before the answer
  /// arrives states something about the account that may not be true.
  bool? _granted;
  late bool _saved;
  int _latestDecision = 0;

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
      if (mounted) setState(() => _granted = _saved = granted);
    } on Object {
      if (mounted) setState(() => _unreadable = true);
    }
  }

  Future<void> _set(bool granted) async {
    if (widget.withdrawalOnly && (granted || _granted != true)) return;
    final decision = ++_latestDecision;
    setState(() => _granted = granted);

    try {
      await ref
          .read(authRepositoryProvider)
          .setMarketingConsent(
            granted: granted,
            documentVersion: LegalDocuments.currentVersion,
          );
      // Writes finish in tap order. Only a confirmed decision is a safe
      // fallback if the latest save fails.
      _saved = granted;
    } on Object catch (error) {
      if (!mounted || decision != _latestDecision) return;
      setState(() => _granted = _saved);
      _complain(
        error is AuthFailure
            ? authFailureMessage(error)
            : 'Tercihiniz kaydedilemedi. Lütfen tekrar deneyin.',
      );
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
    final enabled = !loading && !(widget.withdrawalOnly && _granted == false);
    final description = switch (_granted) {
      null when _unreadable => 'Tercihiniz okunamadı.',
      null when widget.withdrawalOnly => 'Tercihiniz kontrol ediliyor.',
      true when widget.withdrawalOnly =>
        'İzninizi buradan geri çekebilirsiniz.',
      false when widget.withdrawalOnly => 'Pazarlama izniniz kapalı.',
      _ =>
        'İsteğe bağlı. Randevu, yorum ve nöbetçi eczane '
            'bildirimleri bundan bağımsızdır.',
    };

    return Semantics(
      toggled: _granted,
      enabled: enabled,
      button: _unreadable,
      label: _unreadable
          ? 'Kampanya ve duyuru bildirimleri. Tercihiniz okunamadı. Tekrar dene'
          : 'Kampanya ve duyuru bildirimleri',
      onTap: switch (_granted) {
        null when _unreadable => _load,
        null => null,
        false when widget.withdrawalOnly => null,
        final granted => () => _set(!granted),
      },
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
                    description,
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
                  // In Settings the switch stays
                  // usable during a save: the state has already moved, and
                  // locking it would strand anyone who changed their mind
                  // twice on a slow connection.
                  onChanged: enabled ? _set : null,
                  inactiveThumbColor: colors.highContrast
                      ? null
                      : colors.surface,
                  inactiveTrackColor: colors.highContrast
                      ? null
                      : colors.surfaceMuted,
                  trackOutlineColor: colors.highContrast
                      ? null
                      : WidgetStatePropertyAll(colors.border),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

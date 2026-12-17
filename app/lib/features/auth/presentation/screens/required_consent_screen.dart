import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/mark_checkbox.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/feedback/app_skeleton.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
import 'package:citymate/features/auth/presentation/widgets/delete_account_button.dart';
import 'package:citymate/features/auth/presentation/widgets/marketing_consent_row.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// A signed-in account without proof, including OAuth and legacy sessions.
class RequiredConsentScreen extends ConsumerWidget {
  const RequiredConsentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    if (state is! AuthAuthenticated ||
        state.requiresPasswordReset ||
        !state.needsRegistration) {
      return const SizedBox.shrink();
    }
    return _ConsentForm(key: ValueKey(state.user.id), session: state);
  }
}

class _ConsentForm extends ConsumerStatefulWidget {
  const _ConsentForm({required this.session, super.key});
  final AuthAuthenticated session;

  @override
  ConsumerState<_ConsentForm> createState() => _ConsentFormState();
}

class _ConsentFormState extends ConsumerState<_ConsentForm> {
  bool _accepted = false;
  bool _attempted = false;
  bool _showOptions = false;

  Future<void> _submit() async {
    if (!_accepted) {
      setState(() => _attempted = true);
      return;
    }
    await ref
        .read(authControllerProvider.notifier)
        .acceptRegistration(
          widget.session.user.id,
          ConsentDecisions(
            documentVersion: LegalDocuments.currentVersion,
            accepted: _accepted,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    const label = 'Üç belgeyi okudum ve kabul ediyorum.';
    final colors = context.colors;
    final status = widget.session.registration;
    final saving = status == RegistrationStatus.saving;
    final missing = _attempted && !_accepted;
    final controller = ref.read(authControllerProvider.notifier);
    final message = switch (status) {
      RegistrationStatus.outdated =>
        'Güncel belgeleri görmek için CityMate’i güncelleyin.',
      RegistrationStatus.failed =>
        'Onay durumunuz alınamadı. Bağlantınızı kontrol edip tekrar deneyin.',
      RegistrationStatus.saveFailed =>
        'Onayınız kaydedilemedi. Lütfen tekrar deneyin.',
      _ when missing => 'Devam edebilmek için bu onay gereklidir.',
      _ => null,
    };
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && !saving) await controller.signOut();
      },
      child: AuthShell(
        title: 'Belgeleri inceleyin',
        subtitle: switch (status) {
          RegistrationStatus.checking => 'Onay durumunuz kontrol ediliyor.',
          RegistrationStatus.failed || RegistrationStatus.outdated =>
            'Hesap seçeneklerine onay vermeden de ulaşabilirsiniz.',
          _ =>
            'Hesabınızı kullanmak için aşağıdaki üç belgeyi inceleyip onaylayın.',
        },
        onBack: saving ? null : controller.signOut,
        backLabel: 'Çıkış yap',
        children: [
          if (status == RegistrationStatus.checking)
            const AppSkeleton(
              isLoading: true,
              child: Text(
                'Kullanım Koşulları\nGizlilik Politikası\nKVKK Aydınlatma Metni',
              ),
            )
          else if (status != RegistrationStatus.failed &&
              status != RegistrationStatus.outdated) ...[
            for (final document in [
              LegalDocuments.terms,
              LegalDocuments.privacy,
              LegalDocuments.kvkk,
            ])
              Semantics(
                link: true,
                child: InkWell(
                  onTap: saving
                      ? null
                      : () => context.push(
                          AppRoutes.legalDocumentPath(document.id),
                        ),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: colors.hairline),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            document.title,
                            style: AppTextStyles.body.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          AppIcons.forward,
                          size: 18,
                          color: colors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.space2),
            Row(
              children: [
                MarkCheckbox(
                  value: _accepted,
                  semanticLabel: label,
                  hasError: missing,
                  onChanged: saving
                      ? null
                      : (value) => setState(() => _accepted = value),
                ),
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (message != null)
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: AppTextStyles.bodySmall.copyWith(color: colors.error),
              ),
            ),
          const SizedBox(height: AppSpacing.space2),
          if (status == RegistrationStatus.failed)
            PulseButton(
              label: 'Tekrar dene',
              onPressed: controller.checkRegistration,
            )
          else if (status == RegistrationStatus.required ||
              status == RegistrationStatus.saveFailed ||
              saving)
            PulseButton(
              label: 'Onayla ve devam et',
              isLoading: saving,
              onPressed: saving ? null : _submit,
            ),
          if (!saving && status != RegistrationStatus.checking) ...[
            Semantics(
              expanded: _showOptions,
              child: TextButton(
                onPressed: () => setState(() => _showOptions = !_showOptions),
                child: Text(
                  'Hesap seçenekleri',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
            if (_showOptions) ...[
              const MarketingConsentRow(withdrawalOnly: true),
              DeleteAccountButton(userId: widget.session.user.id),
            ],
          ],
        ],
      ),
    );
  }
}

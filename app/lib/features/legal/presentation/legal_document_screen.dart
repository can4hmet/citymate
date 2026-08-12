import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/components/navigation/app_top_bar.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/legal/domain/legal_document.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Renders one legal document.
///
/// Reachable from the sign-up consents and from Settings. It works with no
/// connection because the text is compiled in — a user cannot be asked to
/// agree to something they are unable to open.
class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({required this.documentId, super.key});

  final String documentId;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final document = LegalDocuments.byId[documentId];

    if (document == null) {
      // A deep link can carry any id. Better an honest empty state than a
      // crash or a blank page.
      return Scaffold(
        backgroundColor: colors.background,
        appBar: const AppTopBar(title: 'Belge'),
        body: Center(
          child: AppEmptyState(
            variant: AppEmptyStateVariant.noResults,
            title: 'Belge bulunamadı',
            message:
                'Aradığınız belge kaldırılmış veya adresi değişmiş olabilir.',
            actionLabel: 'Ana sayfaya dön',
            onAction: () => context.go(AppRoutes.home),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppTopBar(title: document.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space3,
          AppSpacing.space2,
          AppSpacing.space3,
          AppSpacing.space6,
        ),
        children: [
          _DocumentMeta(document: document),
          const SizedBox(height: AppSpacing.space4),
          for (final section in document.sections) ...[
            Text(
              section.heading,
              style: AppTextStyles.body
                  .weighted(FontWeight.w800)
                  .copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.space1),
            for (final paragraph in section.body)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.space1),
                child: Text(
                  paragraph,
                  style: AppTextStyles.body.copyWith(
                    color: colors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.space3),
          ],
        ],
      ),
    );
  }
}

class _DocumentMeta extends StatelessWidget {
  const _DocumentMeta({required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final date = document.effectiveFrom;
    final formatted =
        '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.space2),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SÜRÜM ${document.version}  ·  YÜRÜRLÜK $formatted',
            style: AppTextStyles.labelSmall.copyWith(
              color: colors.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.space1),
          // Saying this out loud is the point. CLAUDE.md §1.13 requires a
          // lawyer to review these before real data or payments; hiding
          // that from the user while asking them to agree would be the
          // dishonest version of the same situation.
          Text(
            'Bu metin taslak hâlindedir ve hukuki incelemeden geçmemiştir. '
            'Uygulama gerçek kullanıcı verisi toplamaya veya ödeme almaya '
            'başlamadan önce avukat onaylı sürümüyle değiştirilecektir.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

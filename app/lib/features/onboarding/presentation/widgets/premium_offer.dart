import 'dart:async';

import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/legal/presentation/legal_document_screen.dart';
import 'package:citymate/features/onboarding/presentation/widgets/premium_map.dart';
import 'package:citymate/features/premium/domain/premium_plan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// The textured onboarding field carries more tint than a flat surface.
// Keep plan details on their original opaque-card colour.
extension _OfferInk on AppColorScheme {
  Color get fieldCaption => Color.lerp(textSecondary, textPrimary, .22)!;
}

/// A preview of the planned subscription. Only the free exit, which lives
/// outside this scroll view in the first-run flow, advances onboarding.
class PremiumOffer extends StatelessWidget {
  const PremiumOffer({super.key});

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.sizeOf(context).width < 340
        ? AppSpacing.space2
        : AppSpacing.space3;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PremiumCrest(),
              const SizedBox(height: AppSpacing.space3),
              const _Benefits(),
              const SizedBox(height: AppSpacing.space2),
              Semantics(
                header: true,
                child: Text(
                  'Abonelik seçenekleri',
                  style: AppTextStyles.heading.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.space1),
              const _Plans(),
              const _LegalLinks(),
            ],
          ),
        ),
      ),
    );
  }
}

class PremiumCrest extends StatelessWidget {
  const PremiumCrest({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // In Baloo 2 ExtraBold, “Premium” spans just over four em.
        // Use the compact display size only if it would break mid-word.
        final titleWidth =
            MediaQuery.textScalerOf(
              context,
            ).scale(AppTextStyles.display.fontSize!) *
            4.1;
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CITYMATE',
              style: AppTextStyles.label.copyWith(
                color: colors.fieldCaption,
                letterSpacing: 2,
              ),
            ),
            Semantics(
              header: true,
              child: Text(
                'Premium',
                style: AppTextStyles.display.copyWith(
                  color: colors.textPrimary,
                  fontSize: titleWidth > width ? 32 : null,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.half),
            Text(
              'Şehri çevrimdışı keşfedin.',
              style: AppTextStyles.bodyLarge.copyWith(
                color: colors.fieldCaption,
              ),
            ),
          ],
        );

        if (width < 300 || titleWidth > width * .54) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: SizedBox(width: 168, child: PremiumMap())),
              title,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: title),
            SizedBox(width: width * .46, child: const PremiumMap()),
          ],
        );
      },
    );
  }
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, title, detail) in const [
          (
            AppIcons.offlineMode,
            'İnternetsiz harita',
            'Şehir paketini indirip yanınızda taşıyın.',
          ),
          (
            AppIcons.assistant,
            'Pusula asistanı',
            'Yakınınızdaki yerleri Pusula’ya sorun.',
          ),
          (
            AppIcons.rate,
            'Sınırsız favori ve koleksiyon',
            'Sevdiğiniz yerleri listelere ayırın.',
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space2),
            child: Row(
              children: [
                Icon(icon, size: 24, color: colors.premiumGold),
                const SizedBox(width: AppSpacing.space2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodyLarge
                            .weighted(FontWeight.w800)
                            .copyWith(color: colors.textPrimary),
                      ),
                      Text(
                        detail,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.fieldCaption,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const PremiumComparison(),
      ],
    );
  }
}

/// Group the shared features so even a narrow screen never needs to
/// squeeze two plan columns alongside a feature name.
class PremiumComparison extends StatefulWidget {
  const PremiumComparison({super.key});

  @override
  State<PremiumComparison> createState() => _PremiumComparisonState();
}

class _PremiumComparisonState extends State<PremiumComparison> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final duration = context.reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          button: true,
          child: InkWell(
            onTap: () => setState(() => _open = !_open),
            borderRadius: BorderRadius.circular(AppRadii.small),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tüm özellikleri karşılaştır',
                      style: AppTextStyles.body
                          .weighted(FontWeight.w700)
                          .copyWith(color: colors.textPrimary),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? -.25 : .25,
                    duration: duration,
                    child: Icon(
                      AppIcons.forward,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_open)
          for (final (title, features) in const [
            (
              'Ücretsiz ve Premium',
              [
                'Harita, kategoriler ve arama',
                'Toplu taşıma ve duraklar',
                'İşletme profilleri ve menüler',
                'Yorum, puan ve randevu',
                'Nöbetçi eczane uyarısı',
              ],
            ),
            (
              'Premium ile ek olarak',
              [
                'Pusula asistanı',
                'Çevrimdışı şehir paketi',
                'Reklamsız kullanım',
                'Tüm harita temaları',
                'Sınırsız favori ve koleksiyon',
                'Akıllı filtreler',
                'Fiyat ve menü takibi',
                'Erken erişim ve Premium rozeti',
              ],
            ),
          ]) ...[
            const SizedBox(height: AppSpacing.space1),
            Semantics(
              header: true,
              child: Text(
                title,
                style: AppTextStyles.body
                    .weighted(FontWeight.w800)
                    .copyWith(color: colors.textPrimary),
              ),
            ),
            for (final feature in features)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.half),
                child: Row(
                  children: [
                    Icon(
                      AppIcons.fieldValid,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.space1),
                    Expanded(
                      child: Text(
                        feature,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.fieldCaption,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.space1),
          ],
        Divider(height: 1, color: colors.border),
      ],
    );
  }
}

class _Plans extends StatefulWidget {
  const _Plans();

  @override
  State<_Plans> createState() => _PlansState();
}

class _PlansState extends State<_Plans> {
  PremiumPlan _selected = PremiumPlan.initial;

  void _select(PremiumPlan plan) {
    if (plan == _selected) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selected = plan);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
            side: BorderSide(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final plan in const [
                PremiumPlan.yearly,
                PremiumPlan.monthly,
              ]) ...[
                if (plan == PremiumPlan.monthly) const Divider(height: 1),
                _PlanRow(
                  plan: plan,
                  selected: plan == _selected,
                  onTap: () => _select(plan),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        Semantics(
          liveRegion: true,
          child: Text(
            'Premium henüz satışta değil. ${_selected.label} plan için 7 gün ücretsiz deneme planlıyoruz.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.fieldCaption,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.plan,
    required this.selected,
    required this.onTap,
  });
  final PremiumPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = AppTextStyles.bodyLarge
        .weighted(FontWeight.w800)
        .copyWith(color: colors.textPrimary);
    final detail = AppTextStyles.bodySmall.copyWith(
      color: colors.textSecondary,
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      excludeSemantics: true,
      label: [
        plan.label,
        '${plan.price} / ${plan.period}',
        plan.caption,
        ?plan.badge,
      ].join(', '),
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          color: selected ? colors.brand.withValues(alpha: .08) : null,
          padding: const EdgeInsets.all(AppSpacing.space2),
          child: Row(
            children: [
              Icon(
                selected ? AppIcons.fieldValid : AppIcons.ruleUnmet,
                color: selected ? colors.accent : colors.textSecondary,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.space1 + AppSpacing.half),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.space1,
                  runSpacing: AppSpacing.half,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.space1,
                          children: [
                            Text(plan.label, style: title),
                            if (plan.badge case final badge?)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                  color: colors.premiumGold.withValues(
                                    alpha: .18,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.space1,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    badge,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Text(plan.caption, style: detail),
                      ],
                    ),
                    Text.rich(
                      TextSpan(
                        text: plan.price,
                        style: title,
                        children: [
                          TextSpan(text: ' / ${plan.period}', style: detail),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalLinks extends StatelessWidget {
  const _LegalLinks();

  // Before onboarding is complete the router redirects every app path
  // to the flow. Present only these bundled documents over that route.
  void _open(BuildContext context, String id) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => LegalDocumentScreen(documentId: id)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.bodySmall
        .weighted(FontWeight.w700)
        .copyWith(color: context.colors.fieldCaption);
    Widget link(String label, VoidCallback tap) {
      return TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
        ),
        onPressed: tap,
        child: Text(label, style: style, textAlign: TextAlign.center),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        link('Koşullar', () => _open(context, LegalDocuments.termsId)),
        link('Gizlilik', () => _open(context, LegalDocuments.privacyId)),
        link('Satın alımları geri yükle', () {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Premium henüz satışta değil. Satın alımları geri yükleme şu anda kullanılamıyor.',
                ),
              ),
            );
        }),
      ],
    );
  }
}

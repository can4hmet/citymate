import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/premium/domain/premium_plan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// The band that opens the paywall.
///
/// **Built from the product's own mark, not a stock trophy.** The usual
/// paywall opens with a purple 3D crown or a gem, which says "this is a
/// paid tier" in a visual language borrowed from every other paid tier.
/// CityMate already owns a shape — the location pin — so the crest is that
/// pin, oversized and bled off the right edge in gold, with the wordmark
/// set against it. Gold because §10 assigns that colour exactly one job in
/// this product: marking what Premium touches.
///
/// The silhouette (`mark_mono.png`) is used rather than the full-colour
/// mark because the pin in the real mark is negative space — on a gold
/// ground the hole fills in and the pin disappears.
class PremiumCrest extends StatelessWidget {
  const PremiumCrest({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gold = colors.premiumGold;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      child: Container(
        // Let the title wrap on small screens and at larger text scales.
        constraints: const BoxConstraints(minHeight: 116),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              gold.withValues(alpha: 0.22),
              gold.withValues(alpha: 0.06),
            ],
          ),
          border: Border.all(color: gold.withValues(alpha: 0.28)),
          borderRadius: BorderRadius.circular(AppRadii.cardLarge),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // The mark at a scale that reads as texture rather than as a
            // logo, running off the edge so the band has somewhere to go.
            // Its size and the band's height are a pair: shrink the band
            // and this gets cut in half, which is what happened the one
            // time the crest was trimmed to buy vertical space.
            Positioned(
              right: -34,
              top: -26,
              child: Opacity(
                opacity: 0.16,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(gold, BlendMode.srcIn),
                  child: const Image(
                    image: AssetImage('assets/brand/mark_mono.png'),
                    height: 172,
                    // Decorative: the name is set in text beside it, so
                    // announcing it again would just be noise.
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.space2 + 2),
              child: Row(
                children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.mode(gold, BlendMode.srcIn),
                    child: const Image(
                      image: AssetImage('assets/brand/mark_mono.png'),
                      height: 44,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'CITYMATE',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: gold,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Premium',
                          style: AppTextStyles.display.copyWith(
                            color: colors.textPrimary,
                            fontSize: 30,
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Free against Premium, line by line.
///
/// **The free column is not empty, and that is the point.** §8 is explicit
/// that the free app is complete — exploring, filtering, transit, reviews
/// and appointments all work without paying — so a table listing only what
/// is withheld would misrepresent the product it is selling. The first
/// four rows are ticked in both columns, which is what makes the last six
/// read as additions rather than as a hostage list.
///
/// The pharmacy-on-duty alert sits in the free column deliberately: §8
/// keeps it outside the paywall because it can matter at three in the
/// morning, and saying so here is worth more than the row it costs.
///
/// "Pusula asistanı" is named rather than described here. The table is a
/// list of rows, not a place to explain a feature; what it is — an
/// assistant that answers only from this app's own data — belongs to the
/// slide that introduces it and to the assistant's own screen.
class PremiumComparison extends StatelessWidget {
  const PremiumComparison({super.key});

  /// (row label, included in the free version).
  static const _rows = <(String, bool)>[
    ('Harita, kategoriler, arama', true),
    ('Toplu taşıma ve duraklar', true),
    ('Yorum, puan ve randevu', true),
    ('Nöbetçi eczane uyarısı', true),
    // First in the paid block, because it is the row nobody can guess the
    // meaning of from the free tier — the rest of this list is "more of
    // what you already have".
    ('Pusula asistanı', false),
    ('Çevrimdışı şehir paketi', false),
    ('Reklamsız kullanım', false),
    ('Tüm harita temaları', false),
    ('Sınırsız favori ve koleksiyon', false),
    ('Akıllı filtreler', false),
    ('Fiyat ve menü takibi', false),
  ];

  /// Wide enough for the longer column heading at label size, with a tick
  /// centred under it.
  static const _column = 62.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GlassSurface(
      borderRadius: AppRadii.card,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space2,
        AppSpacing.space2,
        AppSpacing.half,
        AppSpacing.space2,
      ),
      child: Stack(
        children: [
          // A tint down the Premium column, full height, behind the rows.
          // It does the job a bolder header would do — say which column
          // the page is about — without shouting again in every row.
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: _column,
                decoration: BoxDecoration(
                  color: colors.premiumGold.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadii.small),
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Spacer(),
                  SizedBox(
                    width: _column,
                    child: Text(
                      'ÜCRETSİZ',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: _column,
                    child: Text(
                      'PREMIUM',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.premiumGold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.half),
              for (final (index, (label, inFree)) in _rows.indexed)
                _ComparisonRow(
                  label: label,
                  inFree: inFree,
                  // One rule where the free rows end and the paid ones
                  // begin, rather than a rule under every row. It is the
                  // only division in this table that means anything.
                  dividedAbove: index > 0 && _rows[index - 1].$2 && !inFree,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.label,
    required this.inFree,
    required this.dividedAbove,
  });

  final String label;
  final bool inFree;
  final bool dividedAbove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dividedAbove)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.half + 2),
            child: Container(height: 1, color: colors.hairline),
          ),
        Semantics(
          label: inFree
              ? '$label, ücretsiz sürümde ve Premium’da var'
              : '$label, yalnızca Premium’da',
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                SizedBox(
                  width: PremiumComparison._column,
                  child: inFree
                      ? Icon(
                          AppIcons.fieldValid,
                          size: 17,
                          color: colors.textSecondary,
                        )
                      // A dash, not a cross. The row is absent from the
                      // free tier; it did not fail.
                      : Center(
                          child: Container(
                            width: 10,
                            height: 1.5,
                            color: colors.textTertiary,
                          ),
                        ),
                ),
                SizedBox(
                  width: PremiumComparison._column,
                  child: Icon(
                    AppIcons.fieldValid,
                    size: 17,
                    color: colors.premiumGold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The two terms, priced, side by side.
///
/// Selection lives here rather than in the flow because nothing outside
/// this widget acts on it yet: the trial button starts the same seven days
/// either way, and a term is only charged once the store products exist
/// (Sürüm 2). Lifting the state before there is a second reader would be
/// plumbing built for an imagined caller.
class PremiumPlans extends StatefulWidget {
  const PremiumPlans({super.key});

  @override
  State<PremiumPlans> createState() => _PremiumPlansState();
}

class _PremiumPlansState extends State<PremiumPlans> {
  PremiumPlan _selected = PremiumPlan.initial;

  void _select(PremiumPlan plan) {
    if (_selected == plan) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selected = plan);
  }

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final plan in PremiumPlan.values) ...[
            if (plan != PremiumPlan.values.first)
              const SizedBox(width: AppSpacing.space1 + 4),
            Expanded(
              child: _PlanCard(
                plan: plan,
                selected: _selected == plan,
                onTap: () => _select(plan),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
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

    return Semantics(
      button: true,
      selected: selected,
      label: '${plan.label}, ${plan.price} / ${plan.period}, ${plan.caption}',
      excludeSemantics: true,
      child: Material(
        color: selected
            ? colors.brand.withValues(alpha: 0.12)
            : colors.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.space2 - 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(
                color: selected ? colors.brand : colors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // **Term, saving and selection share one line.** The
                // saving had a row to itself, which forced the monthly
                // card to reserve an empty row to match it, and the pair
                // cost about 30dp for one short phrase — enough that the
                // comparison above had to scroll. Shrinking the card
                // costs nothing in reach: the whole card is the tap
                // target and stays far above the 48dp floor, and a
                // control's drawn size may be smaller than its hit area.
                Row(
                  children: [
                    // The label is the only flexible child here. With a
                    // Spacer in the row as well, the two shared the
                    // leftover width and the badge lost its half of it —
                    // "2 ay bedava" arrived as "2 a…", which is worse
                    // than no badge at all.
                    Expanded(
                      child: Text(
                        plan.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall
                            .weighted(FontWeight.w800)
                            .copyWith(color: colors.textPrimary),
                      ),
                    ),
                    // The tick belongs on the card, not only in its
                    // border: colour alone must never be the only signal
                    // that something is selected.
                    if (selected) ...[
                      const SizedBox(width: AppSpacing.half),
                      Icon(AppIcons.fieldValid, size: 16, color: colors.brand),
                    ],
                  ],
                ),
                // The saving sits on its own line under the term. Sharing
                // the line above saved a row, but the badge had to share
                // the width with the label there and came out cramped;
                // this is the one phrase on the card doing the selling.
                if (plan.badge != null) ...[
                  const SizedBox(height: AppSpacing.half),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.half + 2,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.premiumGold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        plan.badge!,
                        maxLines: 1,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.premiumGold,
                        ),
                      ),
                    ),
                  ),
                ] else
                  // Keeps the two cards on the same rhythm without
                  // stretching one of them.
                  const SizedBox(height: AppSpacing.half + 18),
                const SizedBox(height: AppSpacing.half + 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        plan.price,
                        maxLines: 1,
                        style: AppTextStyles.heading.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      ' / ${plan.period}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  plan.caption,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The one reassurance a person wants at the moment they are asked for
/// money, in the app's own hand.
///
/// Handwritten because it is the app speaking rather than labelling
/// anything — a note in the margin instead of more small print. It is the
/// only place in the product that uses the script face.
class PremiumTrialNote extends StatelessWidget {
  const PremiumTrialNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Deneme bitmeden iptal ederseniz ücret alınmaz.',
      textAlign: TextAlign.center,
      style: AppTextStyles.script.copyWith(color: context.colors.textSecondary),
    );
  }
}

/// Terms, privacy, and restore — under the buttons, where a store paywall
/// is expected to carry them.
///
/// Required rather than decorative: §12 says the subscription terms have
/// to be readable before the purchase, not after it, and §8 promises that
/// someone who changes phone can get their subscription back. Both link to
/// something real — the documents open over the flow and come back to it,
/// and restore answers honestly while the store products do not exist.
class PremiumLegalRow extends StatelessWidget {
  const PremiumLegalRow({required this.onRestore, super.key});

  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = AppTextStyles.labelSmall.copyWith(
      color: colors.textSecondary,
    );

    Widget link(String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.small),
      child: Padding(
        // Keeps the tap target at the 44px floor without the labels
        // looking spaced out.
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.half,
          vertical: AppSpacing.half + 2,
        ),
        child: Text(label, style: style),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: link(
            'KOŞULLAR',
            () => context.push(
              AppRoutes.legalDocumentPath(LegalDocuments.termsId),
            ),
          ),
        ),
        Text('·', style: style),
        Flexible(
          child: link(
            'GİZLİLİK',
            () => context.push(
              AppRoutes.legalDocumentPath(LegalDocuments.privacyId),
            ),
          ),
        ),
        Text('·', style: style),
        Flexible(child: link('GERİ YÜKLE', onRestore)),
      ],
    );
  }
}

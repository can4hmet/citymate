import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// What the permission actually buys, shown rather than described.
///
/// **The gap these fill was not a design choice.** Both permission steps
/// were a heading pinned to the top and a card of reasons pinned to the
/// bottom with roughly a third of the screen empty between them. §1.2
/// counts that as an unfinished page, and the honest fix is not decoration
/// — it is putting the thing being asked about on screen. Someone deciding
/// whether to let an app interrupt them is answering "interrupt me with
/// what, exactly"; the answer is a notification, so the page shows one.
///
/// The content is real. These are the three alerts §4 lists as free, in
/// the wording the app would actually use, not lorem filler dressed as a
/// screenshot.
class NotificationPreview extends StatelessWidget {
  const NotificationPreview({super.key});

  static final _items = <(IconData, String, String, String)>[
    (
      AppIcons.notification,
      'Randevunuz yaklaşıyor',
      'Berber Adem · bugün 14:30',
      'şimdi',
    ),
    (
      AppIcons.categoryPharmacy,
      'Nöbetçi eczane',
      'Merkez Eczanesi · 850 m',
      '2 dk',
    ),
    (
      AppIcons.categoryCafe,
      'Yorumunuza yanıt geldi',
      'Kahve Durağı size yanıt verdi',
      '1 sa',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final reduced = context.reducedMotion;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, (icon, title, body, ago)) in _items.indexed)
          Padding(
            padding: EdgeInsets.only(
              bottom: index == _items.length - 1 ? 0 : AppSpacing.space1,
            ),
            child:
                Transform.rotate(
                      // A degree and a half, alternating. Perfectly square
                      // mock-ups read as part of the layout; a slight tilt
                      // reads as something laid on top of it.
                      angle: (index.isEven ? -1.4 : 1.1) * math.pi / 180,
                      child: _NotificationCard(
                        icon: icon,
                        title: title,
                        body: body,
                        when: ago,
                      ),
                    )
                    .animate(
                      // They arrive the way notifications arrive: one, then
                      // the other. Finite, so the page settles.
                      delay: Duration(milliseconds: 240 + index * 520),
                    )
                    .fadeIn(duration: reduced ? Duration.zero : 420.ms)
                    .slideY(
                      begin: reduced ? 0 : -0.35,
                      duration: reduced ? Duration.zero : 520.ms,
                      curve: Curves.easeOutBack,
                    ),
          ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.when,
  });

  final IconData icon;
  final String title;
  final String body;
  final String when;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.space1),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colors.hairline),
        boxShadow: [
          BoxShadow(
            // Tinted to the ground it sits on, never flat black.
            color: AppColors.gradientBottom.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: AppGradients.vertical,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.small)),
            ),
            child: Icon(icon, size: 17, color: AppColors.onBrand),
          ),
          const SizedBox(width: AppSpacing.space1 + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall
                      .weighted(FontWeight.w800)
                      .copyWith(color: colors.textPrimary),
                ),
                Text(
                  body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space1),
          Text(
            when,
            style: AppTextStyles.labelSmall.copyWith(
              color: colors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The same argument for location: a map with the person on it.
///
/// Uses the city plan the intro slides already draw, so the preview is the
/// product's own map rather than a stock illustration of one.
class LocationPreview extends StatelessWidget {
  const LocationPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = context.reducedMotion;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      child: SizedBox(
        height: 152,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Image(
              image: AssetImage('assets/city/plan.jpg'),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            // Enough scrim that the pin and the label stay legible over
            // whatever part of the plan lands behind them.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.background.withValues(alpha: 0.10),
                    colors.background.withValues(alpha: 0.62),
                  ],
                ),
              ),
            ),
            Center(
              child:
                  Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppColors.gradientMid,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.onBrand,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gradientMid.withValues(
                                alpha: 0.55,
                              ),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      )
                      .animate(
                        // Three pulses, then still. An endless loop keeps
                        // the raster thread producing frames for a page
                        // nobody is looking at any more, which §1.9 does
                        // not count as free — and it never lets
                        // pumpAndSettle finish, so nothing downstream of
                        // this page can be tested.
                        onPlay: (c) =>
                            reduced ? null : c.repeat(reverse: true, count: 3),
                      )
                      .scale(
                        begin: const Offset(1, 1),
                        end: Offset(reduced ? 1 : 1.18, reduced ? 1 : 1.18),
                        duration: 1100.ms,
                        curve: Curves.easeInOut,
                      ),
            ),
            Positioned(
              left: AppSpacing.space1 + 4,
              right: AppSpacing.space1 + 4,
              bottom: AppSpacing.space1 + 4,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1 + 4,
                  vertical: AppSpacing.space1,
                ),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  border: Border.all(color: colors.hairline),
                ),
                child: Row(
                  children: [
                    Icon(AppIcons.location, size: 16, color: colors.accent),
                    const SizedBox(width: AppSpacing.space1),
                    Expanded(
                      child: Text(
                        'Size en yakın eczane 850 m',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

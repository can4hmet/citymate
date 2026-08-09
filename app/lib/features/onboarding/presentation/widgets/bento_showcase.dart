import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Which of the three intro slides a showcase belongs to.
enum BentoShowcaseKind { discover, transit, offline }

/// The illustration half of an intro slide, as a bento grid.
///
/// Tiles of different sizes on a shared grid, rather than the single
/// centred icon-in-a-circle each slide used to open with. Two reasons, and
/// the second is the one that matters:
///
/// 1. Three identical centred badges made three slides look like one slide
///    shown three times.
/// 2. A generic icon says "location" or "route" in the abstract. These
///    tiles show the product's own material — the six category colours as
///    real chips, the five transit modes as the coloured lines the map
///    draws, a finished download. Someone swiping through learns what the
///    app contains, not just that it has features.
///
/// **Intrinsically sized, never pinned.** An earlier version fixed the
/// whole grid at 260px and split it with flex factors; that left roughly
/// 67px of usable height per top-row tile while the stat numerals alone
/// needed 110, so every slide overflowed. The page scrolls, so the content
/// states its own height — which also means a larger system text scale
/// grows the tiles instead of bursting them.
///
/// Everything here is presentational. No tile is tappable, and nothing
/// claims to be live data — these are labelled examples, not a dashboard.
class BentoShowcase extends StatelessWidget {
  const BentoShowcase({required this.kind, super.key});

  final BentoShowcaseKind kind;

  @override
  Widget build(BuildContext context) => switch (kind) {
    BentoShowcaseKind.discover => const _DiscoverBento(),
    BentoShowcaseKind.transit => const _TransitBento(),
    BentoShowcaseKind.offline => const _OfflineBento(),
  };
}

/// The six business categories, in the exact colours the map pins use.
class _DiscoverBento extends StatelessWidget {
  const _DiscoverBento();

  static const Map<BusinessCategory, String> _labels = {
    BusinessCategory.pharmacy: 'Eczane',
    BusinessCategory.cafe: 'Kafe',
    BusinessCategory.restaurant: 'Restoran',
    BusinessCategory.market: 'Market',
    BusinessCategory.hospital: 'Hastane',
    BusinessCategory.barber: 'Berber',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                flex: 2,
                child: _Tile(child: _Stat(value: '1.000+', label: 'işletme')),
              ),
              const SizedBox(width: AppSpacing.space1),
              Expanded(
                flex: 3,
                child: _Tile(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(AppIcons.exploreCity, size: 20, color: colors.brand),
                      const SizedBox(height: AppSpacing.half),
                      Text(
                        'Menü, fiyat ve saat — gitmeden önce',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        // Full width, so six chips wrap to two rows rather than four.
        _Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TEK ŞEHİR, TÜM KATEGORİLER',
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.textTertiary,
                ),
              ),
              const SizedBox(height: AppSpacing.space1),
              Wrap(
                spacing: AppSpacing.half,
                runSpacing: AppSpacing.half,
                children: [
                  for (final entry in _labels.entries)
                    _CategoryChip(
                      label: entry.value,
                      color: colors.categories.of(entry.key),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The five transit modes as the coloured lines the map draws.
class _TransitBento extends StatelessWidget {
  const _TransitBento();

  static const Map<TransitMode, String> _labels = {
    TransitMode.metro: 'Metro',
    TransitMode.tram: 'Tramvay',
    TransitMode.bus: 'Otobüs',
    TransitMode.minibus: 'Dolmuş',
    TransitMode.sea: 'Vapur',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'AYNI HARİTADA',
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.textTertiary,
                ),
              ),
              const SizedBox(height: AppSpacing.space1),
              for (final entry in _labels.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.half),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.transit.of(entry.key),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.space1),
                      Text(
                        entry.value,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        const IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Tile(
                  child: _Stat(value: '240 m', label: 'en yakın durak'),
                ),
              ),
              SizedBox(width: AppSpacing.space1),
              Expanded(
                child: _Tile(
                  child: _Stat(value: '18 dk', label: 'tahmini süre'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A finished download and what it buys you.
class _OfflineBento extends StatelessWidget {
  const _OfflineBento();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(AppIcons.offlineMode, size: 20, color: colors.success),
                  const SizedBox(width: AppSpacing.half),
                  Expanded(
                    child: Text(
                      'İstanbul indirildi',
                      style: AppTextStyles.body.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space2),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: 1,
                  minHeight: 6,
                  backgroundColor: colors.hairline,
                  valueColor: AlwaysStoppedAnimation(colors.success),
                ),
              ),
              const SizedBox(height: AppSpacing.space1),
              Text(
                'Harita, menüler ve sefer saatleri cihazında',
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Tile(
                  child: _Badge(
                    icon: AppIcons.emptyOffline,
                    label: 'Uçak modunda',
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              Expanded(
                child: _Tile(
                  child: _Badge(
                    icon: AppIcons.premiumLock,
                    label: 'Premium',
                    color: colors.premiumGold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One bento cell: glass over the mesh field, so the colour behind stays
/// part of the picture instead of being covered by an opaque card.
class _Tile extends StatelessWidget {
  const _Tile({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: AppRadii.card,
      tintOpacity: 0.30,
      padding: const EdgeInsets.all(AppSpacing.space2),
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

/// The "iri sayı" pattern CLAUDE.md §10 describes: a quiet caption under a
/// large numeral, with the emphasis coming from the silence around it
/// rather than from colour.
class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: AppTextStyles.displayLarge.copyWith(
              color: colors.textPrimary,
              fontSize: 28,
            ),
          ),
        ),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(color: colors.textTertiary),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: AppSpacing.half),
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(color: color),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space1,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.half),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: context.colors.textPrimary,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

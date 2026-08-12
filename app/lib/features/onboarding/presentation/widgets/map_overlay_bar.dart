import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The small panel that floats over the city drawing.
///
/// This is the only text any intro slide carries besides its heading, and
/// it earns its place by belonging to the map: a legend that says what the
/// coloured lines mean, or a status line for a download in progress.
/// Neither makes sense as a separate card next to the map, which is why
/// the tiles that used to sit there — a business count, a list of category
/// names — were removed rather than moved.
///
/// Glass because it genuinely floats over something worth blurring, which
/// is the one case §10 allows.
class MapOverlayBar extends StatelessWidget {
  const MapOverlayBar({required this.children, super.key});

  const MapOverlayBar.transitLegend({super.key})
    : children = const [_TransitLegend()];

  const MapOverlayBar.offlineStatus({super.key})
    : children = const [_OfflineStatus()];

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.space1),
      child: GlassSurface(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space1 + 2,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

/// Which colour is which line, and a plain warning that the list is not a
/// promise.
///
/// **It cannot name a fixed set of modes.** §5 is explicit that a city
/// shows only the modes it actually runs: a city with no metro never
/// displays a metro option, and a landlocked one never displays a ferry.
/// A legend that reads "Metro · Tramvay · Otobüs · Dolmuş" as a flat list
/// on the app's second screen promises all four to everyone, and is wrong
/// for most of the country.
///
/// The qualifier is a full sentence above the list, not an item appended
/// to it. A trailing "vapur vb." chip was the first attempt, and it read
/// as a mode called "and so on" sitting in a row of real ones.
///
/// Wrapped rather than a fixed row, so a large text scale reflows instead
/// of clipping a mode off the end.
class _TransitLegend extends StatelessWidget {
  const _TransitLegend();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Ulaşım türleri şehirden şehre değişir',
          style: AppTextStyles.bodySmall.copyWith(color: colors.textTertiary),
        ),
        const SizedBox(height: AppSpacing.half + 2),
        Wrap(
          spacing: AppSpacing.space2,
          runSpacing: AppSpacing.space1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final mode in const [
              TransitMode.metro,
              TransitMode.tram,
              TransitMode.bus,
              TransitMode.minibus,
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(mode.icon, size: 15, color: colors.transit.of(mode)),
                  const SizedBox(width: AppSpacing.half),
                  Text(
                    mode.label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// What a finished download looks like: a name, a size, a state.
class _OfflineStatus extends StatelessWidget {
  const _OfflineStatus();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Icon(AppIcons.offlineMode, size: 18, color: colors.brand),
        const SizedBox(width: AppSpacing.space1),
        Expanded(
          child: Text(
            'İstanbul • 48 MB',
            style: AppTextStyles.bodySmall
                .weighted(FontWeight.w700)
                .copyWith(color: colors.textPrimary),
          ),
        ),
        Icon(AppIcons.fieldValid, size: 16, color: colors.success),
        const SizedBox(width: AppSpacing.half),
        Text(
          'İndirildi',
          style: AppTextStyles.bodySmall.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

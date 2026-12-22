import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// Opens the app's standard bottom sheet — physics-based (spring/friction)
/// drag-to-dismiss via Flutter's own [showModalBottomSheet] simulation
/// rather than a fixed-duration linear transition (CLAUDE.md §1.5), themed
/// to the app's surface/radius tokens.
///
/// Added now even though no feature needs it yet in this increment: the
/// spec makes physics-based panels a binding, product-wide motion rule and
/// bottom sheets are a foundational convention reused constantly later
/// (transit-type picker, filters) — better to establish the pattern once
/// here than duplicate it per-feature.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool enableDrag = true,
}) {
  final colors = context.colors;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    enableDrag: enableDrag,
    sheetAnimationStyle: context.reducedMotion
        ? AnimationStyle.noAnimation
        : null,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet),
      ),
    ),
    builder: (sheetContext) => AppGlassSurface(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space2,
          AppSpacing.space1,
          AppSpacing.space2,
          AppSpacing.space2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (enableDrag)
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.space2),
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              )
            else
              const SizedBox(height: AppSpacing.space1),
            Flexible(child: builder(sheetContext)),
          ],
        ),
      ),
    ),
  );
}

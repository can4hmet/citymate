import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/presentation/widgets/account_button.dart';
import 'package:citymate/features/city/application/selected_city_controller.dart';
import 'package:citymate/features/city/data/city_mask.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

/// One city, and nothing else.
///
/// CLAUDE.md §2's signature: the province opens with its whole boundary on
/// screen, the streets inside it are real, and outside it there is no map at
/// all — not a dimmed one, an absent one. The camera is caged to the
/// province, so the promise cannot be panned out of.
class CityScreen extends ConsumerStatefulWidget {
  const CityScreen({required this.slug, super.key});

  final String slug;

  @override
  ConsumerState<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends ConsumerState<CityScreen> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final atlas = ref.watch(provinceAtlasProvider);

    return Scaffold(
      backgroundColor: colors.voidColor,
      body: atlas.when(
        loading: () => const SizedBox.expand(),
        error: (error, stack) => _CityProblem(
          title: 'Şehir açılamadı',
          message: 'Şehir sınırları okunamadı.',
          onLeave: _backToPicker,
        ),
        data: (atlas) {
          final province = atlas.bySlug(widget.slug);
          if (province == null || !province.isOpen) {
            // A slug nobody has, or one that is real but not open yet.
            // Both are things a link or an old bookmark can produce, and
            // neither is a crash.
            return _CityProblem(
              title: province == null
                  ? 'Böyle bir şehir yok'
                  : 'Bu il henüz açık değil',
              message: province == null
                  ? 'Aradığınız il bulunamadı. Listeden seçebilirsiniz.'
                  : '${province.name} hazır olduğunda burada olacak. '
                        'Şimdilik başka bir şehir seçebilirsiniz.',
              onLeave: _backToPicker,
            );
          }
          return _CityCanvas(province: province, atlas: atlas);
        },
      ),
    );
  }

  Future<void> _backToPicker() async {
    await ref.read(selectedCityControllerProvider.notifier).clear();
    if (!mounted) return;
    context.go(AppRoutes.citySelect);
  }
}

class _CityCanvas extends ConsumerStatefulWidget {
  const _CityCanvas({required this.province, required this.atlas});

  final Province province;
  final ProvinceAtlas atlas;

  @override
  ConsumerState<_CityCanvas> createState() => _CityCanvasState();
}

class _CityCanvasState extends ConsumerState<_CityCanvas> {
  bool _ready = false;

  /// The city's own geometry, pulled out of the atlas once.
  late final Map<String, dynamic>? _geometry = () {
    final feature = featureForSlug(widget.atlas.geoJson, widget.province.slug);
    return feature?['geometry'] as Map<String, dynamic>?;
  }();

  String? _style;
  Object? _styleKey;

  String? _styleFor(String base, MapPalette palette, Color voidColour) {
    final geometry = _geometry;
    if (geometry == null) return null;
    final key = Object.hash(base.length, palette, voidColour);
    if (_style != null && _styleKey == key) return _style;
    _styleKey = key;
    return _style = buildCityMapStyle(
      paintedBaseStyle: buildMapStyle(base, palette),
      palette: palette,
      cityGeometry: geometry,
      voidColour: voidColour,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = MapTheme.defaultFor(Theme.of(context).brightness);
    final palette = theme.palette;
    final base = ref.watch(basemapSkeletonProvider);
    final still = context.reducedMotion || AmbientMotion.debugStill;

    return ColoredBox(
      color: colors.voidColor,
      child: Stack(
        children: [
          Positioned.fill(
            child: base.when(
              loading: () => const SizedBox.expand(),
              error: (error, stack) => const SizedBox.expand(),
              data: (baseStyle) {
                final style = _styleFor(baseStyle, palette, colors.voidColor);
                if (style == null) return const SizedBox.expand();
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final surface = ref.watch(mapSurfaceBuilderProvider)(
                      context,
                      MapSurfaceSpec(
                        styleJson: style,
                        initialCamera: CameraPosition(
                          target: centreOf(widget.province.bounds),
                          // The whole province in frame on arrival, which
                          // §2 asks for by name. Everything after this is
                          // the user's to move.
                          zoom: zoomToFit(
                            widget.province.bounds,
                            constraints.biggest,
                          ),
                        ),
                        cameraBounds: widget.province.bounds,
                        loadColour: colors.voidColor,
                        onReady: () {
                          if (!mounted || _ready) return;
                          setState(() => _ready = true);
                        },
                      ),
                    );
                    return AnimatedOpacity(
                      opacity: _ready ? 1 : 0,
                      duration: still
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                      curve: Curves.easeOut,
                      child: surface,
                    );
                  },
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _CityHeader(province: widget.province),
          ),
        ],
      ),
    );
  }
}

/// The city's name, and the one control that leaves it.
///
/// Glass, because it is genuinely floating over a map — §10 allows it
/// exactly there and nowhere it would be free decoration.
class _CityHeader extends ConsumerWidget {
  const _CityHeader({required this.province});

  final Province province;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.space2,
        MediaQuery.paddingOf(context).top + AppSpacing.space1,
        AppSpacing.space2,
        0,
      ),
      child: AppGlassSurface(
        borderRadius: BorderRadius.circular(999),
        padding: const EdgeInsets.fromLTRB(AppSpacing.space2, 6, 6, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.exploreCity, size: 18, color: colors.textSecondary),
            const SizedBox(width: AppSpacing.space1),
            Flexible(
              child: Text(
                province.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(color: colors.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.space1),
            const AccountButton(),
            Semantics(
              button: true,
              label: 'Şehir değiştir',
              child: InkWell(
                onTap: () async {
                  await ref
                      .read(selectedCityControllerProvider.notifier)
                      .clear();
                  if (context.mounted) context.go(AppRoutes.citySelect);
                },
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    AppIcons.viewList,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityProblem extends StatelessWidget {
  const _CityProblem({
    required this.title,
    required this.message,
    required this.onLeave,
  });

  final String title;
  final String message;
  final Future<void> Function() onLeave;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      variant: AppEmptyStateVariant.error,
      title: title,
      message: message,
      actionLabel: 'Şehir seçin',
      onAction: () => unawaited(onLeave()),
    );
  }
}

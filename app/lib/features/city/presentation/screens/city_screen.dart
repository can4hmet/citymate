import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/presentation/widgets/account_button.dart';
import 'package:citymate/features/city/application/selected_city_controller.dart';
import 'package:citymate/features/city/data/city_mask.dart';
import 'package:citymate/features/city/data/detailed_province_geometry.dart';
import 'package:citymate/features/city/data/province_outline.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/widgets/province_glyph.dart';
import 'package:citymate/features/discovery/application/discovery_controller.dart';
import 'package:citymate/features/discovery/presentation/place_page.dart';
import 'package:citymate/features/map/application/map_view_mode.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:citymate/features/map/data/satellite.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:citymate/features/map/presentation/widgets/map_scale_bar.dart';
import 'package:citymate/features/settings/application/location_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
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

    // Mirrors the picker's own rule (city_canvas_screen.dart): a light app
    // draws a pale sheet, and white status-bar glyphs on it are unreadable.
    final overlay = Theme.of(context).brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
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
            if (province == null) {
              // A slug nobody has — a stale link or a typo. A link or an
              // old bookmark can produce this, and it is not a crash.
              return _CityProblem(
                title: 'Böyle bir şehir yok',
                message: 'Aradığınız il bulunamadı. Listeden seçebilirsiniz.',
                onLeave: _backToPicker,
              );
            }
            return _CityCanvas(
              key: ValueKey(province.slug),
              province: province,
              onLeave: _backToPicker,
            );
          },
        ),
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
  const _CityCanvas({required this.province, required this.onLeave, super.key});

  final Province province;

  /// Clears the chosen city and returns to the picker. Threaded down from
  /// [_CityScreenState] rather than duplicated: it is the one way out of
  /// every failure state this canvas can land in.
  final Future<void> Function() onLeave;

  @override
  ConsumerState<_CityCanvas> createState() => _CityCanvasState();
}

class _CityCanvasState extends ConsumerState<_CityCanvas> {
  bool _ready = false;
  MapViewMode? _temporary;
  int _request = 0;

  // Only the scale listens to camera frames. Rebuilding this whole canvas
  // would also reconfigure the native surface during every pinch.
  final _camera = ValueNotifier<CameraPosition?>(null);

  void _cameraMoved(CameraPosition camera) {
    if (!mounted) return;
    final previous = _camera.value;
    if (previous?.zoom == camera.zoom &&
        previous?.target.latitude == camera.target.latitude) {
      return;
    }
    _camera.value = camera;
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _change(MapViewMode? view) {
    setState(() {
      _request++;
      _temporary = view;
    });
  }

  void _fallback(int request) {
    if (!mounted || _request != request) return;
    _change(MapViewMode.street);
    if (ModalRoute.isCurrentOf(context) != true) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Uydu yüklenemedi. Sokak görünümü açık. Bağlantını kontrol edip tekrar dene.',
          ),
        ),
      );
  }

  String? _style;
  Object? _styleKey;

  /// Builds (and caches) the map style once both halves it needs — the
  /// painted basemap and the province's own detailed geometry — are in
  /// hand. The geometry comes from [detailedProvinceGeometryProvider], not
  /// from the country-scale atlas: that atlas is simplified hard for the
  /// all-81 picker, and drawing that coarse copy on a screen looked at from
  /// a city's distance is exactly the faceted edge CLAUDE.md §2 rules out.
  String _styleFor(
    String base,
    MapPalette palette,
    Color voidColour,
    Map<String, dynamic> geometry,
    List<PublishedPlace> places,
    Color hospitalColor,
    bool satellite,
    TextScaler textScaler,
  ) {
    final key = (
      base,
      palette,
      voidColour,
      geometry,
      places,
      hospitalColor,
      satellite,
      textScaler,
    );
    final cached = _style;
    if (cached != null && _styleKey == key) return cached;
    _styleKey = key;
    return _style = buildCityMapStyle(
      paintedBaseStyle: buildMapStyle(
        base,
        palette,
        satellite: satellite,
        textScaler: textScaler,
      ),
      palette: palette,
      cityGeometry: geometry,
      voidColour: voidColour,
      hospitals: places,
      hospitalColor: hospitalColor,
    );
  }

  /// The one failure card this canvas ever shows. A missing basemap and a
  /// province with no geometry are indistinguishable "no map" failures to
  /// whoever is looking at the screen, so they get the same message rather
  /// than two guesses at what went wrong.
  Widget _mapProblem() => _CityProblem(
    title: 'Harita açılamadı',
    message:
        'Şehir haritası şu anda gösterilemiyor. Uygulamayı kapatıp '
        'yeniden açmak çoğu zaman yeterli oluyor.',
    onLeave: widget.onLeave,
  );

  void _openPage(Widget page) {
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    unawaited(
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page)),
    );
  }

  void _openHospital(Map<String, dynamic> properties) {
    // MapLibre hit testing is asynchronous. A new session or an intervening
    // block can invalidate the tapped feature before the answer arrives.
    if (!mounted || widget.province.slug != 'mersin') return;
    final feed = ref.read(
      cityPlacesProvider((city: widget.province.slug, query: '')),
    );
    if (feed.isLoading || feed.hasError || !feed.hasValue) return;
    for (final place in feed.requireValue.items) {
      if (place.id == properties['place_id']) {
        _openPage(
          PlacePage(
            place: place,
            sessionKey: ref.read(authControllerProvider).sessionKey,
          ),
        );
        return;
      }
    }
  }

  Widget _bottomControls({required bool showHospitals, required bool retry}) {
    final slug = widget.province.slug;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space2,
            0,
            AppSpacing.space2,
            AppSpacing.space2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<CameraPosition?>(
                valueListenable: _camera,
                builder: (_, camera, _) => camera == null
                    ? const SizedBox.shrink()
                    : MapScaleBar(camera: camera),
              ),
              if (showHospitals || retry)
                Padding(
                  // Keep the native attribution corner tappable even when
                  // the retry label wraps on a narrow phone.
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space4,
                    AppSpacing.space1 + AppSpacing.half,
                    AppSpacing.space4,
                    0,
                  ),
                  child: Center(
                    child: FilledButton.tonalIcon(
                      icon: Icon(
                        retry ? AppIcons.refresh : AppIcons.categoryHospital,
                      ),
                      label: Text(
                        retry ? 'Hastaneleri yeniden yükle' : 'Hastaneler',
                        textAlign: TextAlign.center,
                      ),
                      onPressed: retry
                          ? () => ref.invalidate(
                              cityPlacesProvider((city: slug, query: '')),
                            )
                          : () => _openPage(HospitalListPage(city: slug)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = MapTheme.defaultFor(Theme.of(context).brightness);
    final palette = theme.palette;
    final base = ref.watch(basemapSkeletonProvider);
    final geometry = ref.watch(
      detailedProvinceGeometryProvider(widget.province.slug),
    );
    final slug = widget.province.slug;
    ref.listen(mapViewModeProvider, (_, next) => _change(null));
    final mode = _temporary ?? ref.watch(mapViewModeProvider);
    final requested = mode == MapViewMode.satellite;
    final request = _request;
    final source = requested
        ? ref.watch(satelliteImageProvider(widget.province))
        : null;
    if (source?.hasError ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fallback(request));
    }
    final satellite = source?.asData?.value;
    final feed = slug == 'mersin'
        ? ref.watch(cityPlacesProvider((city: slug, query: '')))
        : null;
    final places = feed != null && !feed.isLoading && !feed.hasError
        ? feed.asData?.value.items ?? const <PublishedPlace>[]
        : const <PublishedPlace>[];
    final outline = ref
        .watch(provinceOutlinesProvider)
        .value?[widget.province.slug];
    final showLocation =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        ref.watch(mapLocationVisibleProvider);
    final still = context.reducedMotion || AmbientMotion.debugStill;

    return ColoredBox(
      color: colors.voidColor,
      child: Stack(
        children: [
          // §0's structural fix: the province's own shape is the Stack's
          // permanent bottom layer, mounted on the first build — not a
          // branch of `base.when()` below. That branch only covers the wait
          // for the style JSON to be read off disk; the map surface stays
          // invisible well past that, until `onStyleLoadedCallback` fires,
          // which includes real tile and style load time. That gap was a
          // third, uncaught blank window (see
          // docs/sehir-haritasi-tasarim.md). The map crossfades in on top
          // of this scene; it never replaces it.
          Positioned.fill(
            child: _ProvinceArrival(
              key: const Key('city-arrival-scene'),
              province: widget.province,
              outline: outline,
              still: still,
            ),
          ),
          Positioned.fill(
            child: base.when(
              loading: () => const SizedBox.expand(),
              error: (error, stack) => _mapProblem(),
              data: (baseStyle) => geometry.when(
                // Same treatment as the basemap's own wait: this layer
                // stays transparent so the arrival scene underneath keeps
                // showing through, rather than the two waits racing to
                // paint two different placeholders.
                loading: () => const SizedBox.expand(),
                // A province in `provinceAtlasProvider`'s list with no
                // matching file under `assets/geo/cities/` would be a
                // data-integrity bug rather than a network hiccup (every
                // slug the atlas can name has a detailed file — see
                // geo_assets_test.dart) — but it looks the same from this
                // screen either way: no map, same message, same way out.
                error: (error, stack) => _mapProblem(),
                data: (cityGeometry) {
                  final style = _styleFor(
                    baseStyle,
                    palette,
                    colors.voidColor,
                    cityGeometry,
                    places,
                    colors.categories.hospital,
                    satellite != null,
                    MediaQuery.textScalerOf(context),
                  );
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      // The whole province in frame on arrival, which §2
                      // asks for by name. Everything after this is the
                      // user's to move.
                      final arrivalZoom = zoomToFit(
                        widget.province.bounds,
                        constraints.biggest,
                      );
                      final initialCamera = CameraPosition(
                        target: centreOf(widget.province.bounds),
                        zoom: arrivalZoom,
                      );
                      final surface = ref.watch(mapSurfaceBuilderProvider)(
                        context,
                        MapSurfaceSpec(
                          showLocation: showLocation,
                          styleJson: style,
                          satellite: satellite,
                          onSatelliteError: satellite == null
                              ? null
                              : () => _fallback(request),
                          tappableLayers: places.isEmpty
                              ? const []
                              : const [cityPlacesLayerId],
                          onFeatureTap: places.isEmpty ? null : _openHospital,
                          initialCamera: initialCamera,
                          onCameraMove: _cameraMoved,
                          cameraBounds: widget.province.bounds,
                          // A small tolerance below the arrival frame
                          // itself, so rounding never rejects the exact
                          // zoom the camera opened at, but pinching out
                          // still cannot shrink the province much past
                          // where §2 says it should already sit on screen.
                          minZoom: arrivalZoom - 0.15,
                          // The tile source stops carrying new detail past
                          // roughly z14; 18 lets someone inspect in close
                          // without magnifying nothing.
                          maxZoom: 18,
                          loadColour: colors.voidColor,
                          onReady: () {
                            if (!mounted || _ready) return;
                            _camera.value ??= initialCamera;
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
          ),
          if (_ready && base.hasValue && geometry.hasValue)
            _bottomControls(
              showHospitals: places.isNotEmpty,
              retry: feed?.hasError ?? false,
            ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CityHeader(
                  key: const Key('city-rail'),
                  province: widget.province,
                  still: still,
                ),
                if (_ready)
                  _ViewControl(
                    requested: requested,
                    loading: source?.isLoading ?? false,
                    onSwitch: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      _change(
                        requested ? MapViewMode.street : MapViewMode.satellite,
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The province's own shape and name, filling the screen while the real
/// map is still on its way — and staying underneath it once it arrives.
///
/// **Reuses [ProvinceGlyph] at hero scale.** The same widget already draws
/// the province small, inside the picker's selection card, from geometry
/// parsed once and shared through [provinceOutlinesProvider]; there is no
/// second drawing path to build or keep in sync.
///
/// **Three sub-states, not one.** Whether the outline has resolved yet
/// changes what is drawn, never where the plate and name sit — the glyph's
/// slot is reserved at its final size the moment the province is known, so
/// nothing added later ever shifts anything already on screen. See
/// docs/sehir-haritasi-tasarim.md.
///
/// A fourth state — the province's own identity not yet known — belongs to
/// [_CityScreenState], one level up: `atlas.when(loading: ...)` already
/// returns a bare void ground with no plate, no name and no slot, which is
/// exactly what that state calls for, so this widget is never built until
/// a province is in hand.
class _ProvinceArrival extends StatelessWidget {
  const _ProvinceArrival({
    required this.province,
    required this.outline,
    required this.still,
    super.key,
  });

  final Province province;

  /// Null until `provinceOutlinesProvider` resolves — all 81 polygons,
  /// parsed off the main thread. The plate and name do not wait for it;
  /// only the silhouette does.
  final ProvinceOutline? outline;

  final bool still;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final glyphSize =
            (math.min(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    ) *
                    0.56)
                .clamp(160.0, 280.0);
        final strokeWidth = glyphSize * (1.4 / 64);

        final composition = Align(
          alignment: const Alignment(0, 0.05),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: glyphSize,
                height: glyphSize,
                child: AnimatedOpacity(
                  opacity: outline == null ? 0 : 1,
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  child: outline == null
                      ? null
                      : ProvinceGlyph(
                          outline: outline!,
                          // Always brand-coloured: there is no other
                          // treatment left to choose between (see class
                          // doc).
                          colour: colors.brand,
                          size: glyphSize,
                          strokeWidth: strokeWidth,
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.space2),
              // The plate (province.id) is always ≤2 digits and never
              // genuinely needs to shrink, so it sits outside any scaling
              // at its full intended size — the "iri sayı" hero badge
              // (§10) — and grows normally with the OS text-scale
              // setting. Only the name flexes: `Flexible` + a single-line
              // ellipsis, the same technique `_CityHeader` (below) and the
              // picker's own rail use for this exact pairing, so an
              // OS/app text-size increase always has a visible effect
              // instead of a whole-row `FittedBox` silently cancelling it
              // out for the rare long name (Kahramanmaraş,
              // Afyonkarahisar).
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      province.id,
                      style: AppTextStyles.displayLarge.copyWith(
                        fontSize: 34,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.half),
                    Flexible(
                      child: Text(
                        province.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        if (still) return composition;
        // Plays once, on first mount — simultaneous with the rail's own
        // entrance below. Rebuilding this widget later (the outline
        // resolving, for instance) does not replay it: the tree shape at
        // this slot does not change, so the Animate widget's state, and
        // the fact that it already finished, survive the rebuild.
        return composition
            .animate()
            .fadeIn(duration: 260.ms, curve: Curves.easeOutCubic)
            .scale(
              begin: const Offset(0.96, 0.96),
              end: const Offset(1, 1),
              duration: 260.ms,
              curve: Curves.easeOutCubic,
            );
      },
    );
  }
}

/// The rail across the top of the map: the province's identity, and the
/// one control that leaves it.
///
/// Glass, because it is genuinely floating over a map — §10 allows it
/// exactly there and nowhere it would be free decoration.
class _CityHeader extends ConsumerWidget {
  const _CityHeader({required this.province, required this.still, super.key});

  final Province province;

  /// Held on its final frame when motion is reduced — the system setting
  /// or [AmbientMotion.debugStill] — so the rail does not slide in.
  final bool still;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;

    final bar = Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.space2,
        MediaQuery.paddingOf(context).top + AppSpacing.space1,
        AppSpacing.space2,
        0,
      ),
      child: AppGlassSurface(
        borderRadius: BorderRadius.circular(999),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space1,
          vertical: AppSpacing.half,
        ),
        child: Row(
          children: [
            // **One functional glyph, not two.** This used to be a
            // decorative `mapPin` prefix — never tappable — next to a
            // `viewList` icon standing in for "change city", which is a
            // list glyph on a control that does not open a list. A map
            // with a pin on it draws the destination itself, so what this
            // does reads before "Şehir değiştir" does.
            Tooltip(
              message: 'Şehir değiştir',
              child: Semantics(
                button: true,
                label: 'Şehir değiştir',
                child: InkWell(
                  onTap: () async {
                    unawaited(HapticFeedback.selectionClick());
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
                      AppIcons.changeCity,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    province.id,
                    style: AppTextStyles.headingLarge.copyWith(
                      fontSize: 20,
                      height: 1,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.half),
                  Flexible(
                    child: Text(
                      province.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.heading.copyWith(
                        fontSize: 18,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.space1),
            const AccountButton(),
          ],
        ),
      ),
    );

    if (still) return bar;
    // Mirrors the picker's own `_TopBar` entrance exactly
    // (city_canvas_screen.dart) — the same screen family should arrive the
    // same way.
    return bar
        .animate()
        .fadeIn(duration: 300.ms, delay: 60.ms)
        .slideY(
          begin: -0.35,
          end: 0,
          duration: 420.ms,
          curve: Curves.easeOutCubic,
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

class _ViewControl extends StatelessWidget {
  const _ViewControl({
    required this.requested,
    required this.loading,
    required this.onSwitch,
  });

  final bool requested;
  final bool loading;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final target = requested ? 'Sokak' : 'Uydu';
    return SafeArea(
      top: false,
      bottom: false,
      minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.space1),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (requested) ...[
              Flexible(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: colors.surface.withValues(alpha: .95),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      loading
                          ? 'Uydu yükleniyor…'
                          : 'Contains modified Copernicus Sentinel data (2025)',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
            ],
            Semantics(
              button: true,
              excludeSemantics: true,
              label: '$target görünümüne geç',
              onTap: onSwitch,
              child: Material(
                color: colors.surface,
                shape: StadiumBorder(side: BorderSide(color: colors.border)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onSwitch,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 46,
                      minWidth: 46,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            requested ? AppIcons.viewMap : AppIcons.globe,
                            color: colors.accent,
                            size: 19,
                          ),
                          const SizedBox(width: AppSpacing.space1),
                          Text(
                            target,
                            style: AppTextStyles.body
                                .weighted(FontWeight.w700)
                                .copyWith(color: colors.textPrimary),
                          ),
                        ],
                      ),
                    ),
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

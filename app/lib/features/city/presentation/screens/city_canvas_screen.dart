import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/components/controls/brand_ring.dart';
import 'package:citymate/design_system/components/controls/theme_toggle.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/presentation/widgets/account_button.dart';
import 'package:citymate/features/city/application/selected_city_controller.dart';
import 'package:citymate/features/city/data/province_canvas_palette.dart';
import 'package:citymate/features/city/data/province_outline.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/widgets/city_dock.dart';
import 'package:citymate/features/city/presentation/widgets/province_canvas.dart';
import 'package:citymate/features/city/presentation/widgets/province_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Where the app begins: pick the city it is going to be about.
///
/// **One screen with two ways of reading the same 81 provinces.** The map is
/// the one that means something — a country drawn as shapes on the app's own
/// ground — but §4 requires the list to be a *full* alternative rather than a
/// fallback, because a map is unusable with a screen reader and hard work
/// outdoors. Everything the map can do the list can do, and the toggle
/// between them is one tap that never leaves the screen.
///
/// **Searching always shows the list**, whichever mode is on. Filtering a map
/// answers a question nobody asked: if you typed "sirnak" you want to be told
/// where Şırnak is, and a shape that stayed the same colour in the corner of
/// the screen is not that.
///
/// **A tap on a shape opens a card; a tap on a row goes straight in.** Not an
/// inconsistency — a tap on a 3 mm polygon is a guess, and the card is what
/// confirms which guess landed. A row has a name written on it and there is
/// nothing to confirm.
///
/// **The chrome is two pills and one sheet.** Everything at the foot —
/// search, matches, and the card a tap opens — lives on one dock that morphs
/// between them, rather than on panels that appear and disappear.
class CityCanvasScreen extends ConsumerStatefulWidget {
  const CityCanvasScreen({super.key, this.inPortal = false});

  /// True for the copy the launch screen builds behind its opening dot.
  ///
  /// That copy is scenery: it exists so the portal opens onto the real
  /// screen rather than a picture of one, and it is replaced by a freshly
  /// built copy the moment the router moves on. Anything that animates on
  /// arrival therefore plays twice — once unseen behind the portal, once in
  /// front — and the map's opening descent played *backwards* across the
  /// hand-over, because the hidden copy had finished it. Everything that
  /// arrives is held still here, and arrives on the copy somebody is
  /// actually looking at.
  final bool inPortal;

  @override
  ConsumerState<CityCanvasScreen> createState() => _CityCanvasScreenState();
}

class _CityCanvasScreenState extends ConsumerState<CityCanvasScreen> {
  final TextEditingController _search = TextEditingController();

  /// Bumped on every touch. The lit edges on the two controls run for a
  /// while after it and then park — see [BrandRing.wake] for why a light
  /// that only runs once looks broken and one that never stops costs two
  /// thirds of a core.
  final ValueNotifier<int> _wake = ValueNotifier(0);

  String _query = '';
  bool _listMode = false;
  Province? _selected;

  @override
  void dispose() {
    _search.dispose();
    _wake.dispose();
    super.dispose();
  }

  void _handleQuery(String value) {
    setState(() {
      _query = value;
      // A selection made on the map has nothing to do with what is being
      // typed, and leaving its card up over a list of results is a stale
      // answer to a new question.
      _selected = null;
    });
  }

  void _handleShapeTap(Province province) {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _selected = province;
      // Choosing on the map answers the question the query was asking, so
      // the query goes with it and the results close.
      _query = '';
      _search.clear();
      FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  void _clearSelection() => setState(() => _selected = null);

  /// A tap on the sheet, where there is no province.
  ///
  /// It closes whatever is open — the card, the matches, the keyboard — and
  /// does nothing at all when nothing is. §1.6 wants every control to
  /// answer; the ground answering "never mind" is the other half of that.
  void _handleEmptyTap() {
    final focus = FocusManager.instance.primaryFocus;
    final hadFocus = focus != null && focus.hasFocus;
    if (_selected == null && _query.isEmpty && !hadFocus) return;
    if (hadFocus) focus.unfocus();
    setState(() {
      _selected = null;
      _query = '';
      _search.clear();
    });
  }

  void _handleRowTap(Province province) {
    unawaited(_open(province));
  }

  Future<void> _open(Province province) async {
    unawaited(HapticFeedback.mediumImpact());
    await ref
        .read(selectedCityControllerProvider.notifier)
        .select(province.slug);
    if (!mounted) return;
    context.go(AppRoutes.cityPath(province.slug));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final atlas = ref.watch(provinceAtlasProvider);

    // The status bar follows the sheet under it, which now follows the
    // theme: a light app draws a pale sheet, and white glyphs on it are
    // unreadable — which is what the first version of this rule produced
    // when the picker stopped being permanently dark.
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
        // The keyboard must not resize the body. Letting it shrink the
        // Scaffold re-lays out the map, and the country visibly jumps and
        // rescales the moment a letter is typed — the one thing you are
        // looking at moves because you touched something else. The panel
        // lifts itself instead, from viewInsets, a few lines below.
        resizeToAvoidBottomInset: false,
        // The chrome floats over the map, so the map has to reach the top of
        // the screen rather than starting under a status bar.
        body: Listener(
          // Down, not up: the edges light as the finger lands, which is the
          // frame anybody is looking at.
          onPointerDown: (_) => _wake.value++,
          child: atlas.when(
            loading: () => const _CanvasLoading(),
            error: (error, stack) => _CanvasError(
              onRetry: () => ref.invalidate(provinceAtlasProvider),
            ),
            data: _buildCanvas,
          ),
        ),
      ),
    );
  }

  /// Room the panel takes at the foot of the screen, so the country is
  /// framed inside what is left rather than behind it.
  double get _panelHeight => SearchPill.heightFor(context) + 22;

  Widget _buildCanvas(ProvinceAtlas atlas) {
    final results = atlas.search(_query);
    // Watched from here, not from the card: parsing 81 polygons is work,
    // and the frame it must not happen in is the one where somebody has
    // just tapped. Starting it while the map is being looked at means the
    // shape is ready by the time it is wanted. See [provinceOutlinesProvider].
    final outlines = ref.watch(provinceOutlinesProvider).value;
    final chosen = _selected;

    return Stack(
      children: [
        Positioned.fill(
          child: ProvinceCanvas(
            atlas: atlas,
            selected: _selected,
            descend: !widget.inPortal,
            onProvinceTapped: _handleShapeTap,
            onEmptyTap: _handleEmptyTap,
            // What floats over the map. The camera frames the country
            // inside what is left, because the first version framed it
            // inside the whole screen and put İstanbul and the Black Sea
            // coast behind the search panel — drawn, but neither visible
            // nor tappable.
            obscured: EdgeInsets.only(
              top: _chromeHeight(context),
              bottom: MediaQuery.paddingOf(context).bottom + _panelHeight,
            ),
          ),
        ),
        // The full list is the screen-reader alternative §4 requires, and
        // it is reached deliberately, from the toggle. **Typing does not
        // open it.** An earlier version swapped to a full-screen list on
        // the first keystroke, which threw the map away the moment someone
        // pressed "m" — the country vanished to show a list of one thing.
        // Matches now appear in the panel, over the map.
        if (_listMode)
          Positioned.fill(
            child: _ListBackdrop(
              chromeHeight: _chromeHeight(context),
              dockHeight: MediaQuery.paddingOf(context).bottom + _panelHeight,
              child: ProvinceListView(
                provinces: results,
                query: _query,
                topInset: _chromeHeight(context) + AppSpacing.space1,
                bottomInset:
                    MediaQuery.paddingOf(context).bottom + _panelHeight,
                onTap: _handleRowTap,
              ),
            ),
          ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _TopBar(still: widget.inPortal, wake: _wake),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.space2,
              0,
              AppSpacing.space2,
              // Whichever is taller: the home indicator, or the keyboard.
              (MediaQuery.viewInsetsOf(context).bottom == 0
                      ? MediaQuery.paddingOf(context).bottom
                      : MediaQuery.viewInsetsOf(context).bottom) +
                  AppSpacing.space2,
            ),
            child: CityDock(
              wake: _wake,
              controller: _search,
              query: _query,
              results: results,
              listMode: _listMode,
              selected: chosen,
              outline: chosen == null ? null : outlines?[chosen.slug],
              onQueryChanged: _handleQuery,
              onModeChanged: (value) => setState(() => _listMode = value),
              onResultTap: _handleRowTap,
              onOpen: _open,
              onDismiss: _clearSelection,
            ),
          ),
        ),
      ],
    );
  }

  /// How far down the screen the floating chrome reaches.
  ///
  /// Two small pills now, where a 132pt slab used to be. That difference is
  /// most of what got the north of the country back onto the screen.
  double _chromeHeight(BuildContext context) {
    final titleHeight = _TopBar.needsRoom(context)
        ? MediaQuery.textScalerOf(context).scale(20) * 2.2
        : 56.0;
    return MediaQuery.paddingOf(context).top +
        titleHeight.clamp(56, double.infinity) +
        AppSpacing.space2;
  }
}

/// The rail across the top of the map.
///
/// **One rail, not two floating pills.** The pills were two separate objects
/// carrying one idea between them, and each needed its own glass, its own
/// edge and its own shadow to survive over a map. The canvas now frosts its
/// own top edge (see `CanvasFinish`), so the chrome up here does not need a
/// surface at all: the mark, what the screen is for, and the way into
/// settings, laid on the fade like type on paper.
///
/// **The mark carries the brand, the corner carries the control.** The mark
/// is painted in the brand gradient at the full height of the two lines
/// beside it rather than shrunk onto a coloured tile, and the way into
/// settings has moved to the right edge — a rail with one control on it
/// should have that control somewhere predictable, not wherever the title
/// happens to stop.
///
/// **"81 il" is gone from it.** It was a fact about the map rather than
/// something anyone could act on, printed between the two things up here
/// that are — and a count of the provinces on a map of the provinces is a
/// caption for what the reader is already looking at.
class _TopBar extends ConsumerWidget {
  const _TopBar({required this.still, required this.wake});

  /// Held on its final frame behind the launch portal, so the rail does not
  /// slide in twice across the hand-over. See [CityCanvasScreen.inPortal].
  final bool still;

  /// Touches on the screen, so the lit edge can start again. See
  /// [BrandRing.wake].
  final Listenable wake;

  /// How long a lit edge keeps moving after the screen is touched.
  ///
  /// Long enough that it is plainly alive while somebody is using the
  /// picker, short enough that one left open on a table is one producing no
  /// frames.
  static const Duration _beamDwell = Duration(seconds: 14);

  static bool needsRoom(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(20) > 26;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final held = still || context.reducedMotion;
    final compact = needsRoom(context);

    final bar = Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.space2 + 2,
        MediaQuery.paddingOf(context).top + AppSpacing.space1 + 2,
        AppSpacing.space1 + 4,
        0,
      ),
      child: Row(
        children: [
          // **The mark on its own, at the height of the two lines beside
          // it.** It used to sit on a little gradient tile, which is a logo
          // wearing a badge: the plate was doing the work of being
          // brand-coloured while the mark was reduced to a 17pt glyph
          // inside it. Given the full height of the block it needs nothing
          // under it.
          //
          // The silhouette, not the full-colour file: that one's pin is a
          // hole, and here the hole is exactly right — it lets the map show
          // through the middle of the pin.
          if (!compact)
            Image.asset(
              'assets/brand/mark_mono.png',
              height: 42,
              // One flat colour, and it is the surface's own text colour —
              // white on the night sheet, ink on the pale one. §10 says the
              // silhouette takes the on-colour of whatever it is standing on;
              // a mark painted in the brand gradient over a blue map was the
              // brand competing with itself.
              color: colors.textPrimary,
            ),
          if (!compact) const SizedBox(width: AppSpacing.space1 + 4),
          // Expanded, not Flexible: the text block has to absorb the slack
          // or the button ends up wherever the title happens to stop, which
          // is not a corner.
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!compact)
                  Text(
                    'CITYMATE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textTertiary,
                      letterSpacing: 2,
                    ),
                  ),
                Text(
                  'Şehir seçin',
                  maxLines: compact ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.heading.copyWith(
                    color: colors.textPrimary,
                    fontSize: 20,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space1),
          // The theme shortcut, beside the way in rather than buried three
          // taps deep in Ayarlar → Görünüm. It is the setting people change
          // most and the one that changes the whole screen, so it is worth
          // a control on the rail.
          //
          // No ring on this one. Two lit edges side by side is two things
          // shouting; the ring marks the door out of the screen, and this
          // is a switch on it.
          const ThemeToggle(),
          const SizedBox(width: AppSpacing.half),
          // **The way in, in the corner it belongs in.** It used to sit
          // immediately after the title, which put the one control on this
          // rail in the middle of the rail, wherever the title happened to
          // end. In the corner it is always in the same place, and the two
          // things up here — what the screen is, and the way out of it —
          // stop competing for the same spot.
          //
          // The lit ring is the auth flow's, and it means the same thing
          // there and here: this is the control on the screen. It is the
          // only thing on the picker that moves once the descent has
          // landed, which is why it is allowed to move at all.
          BrandRing(
            shape: BoxShape.circle,
            // The same weight as the key at the foot of the screen: two
            // controls given the same treatment have to look like the same
            // kind of thing.
            width: 1.6,
            dwell: _beamDwell,
            wake: wake,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.5
                      : 0.75,
                ),
                shape: BoxShape.circle,
              ),
              child: const AccountButton(),
            ),
          ),
        ],
      ),
    );

    if (held) return bar;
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

/// The ground the list stands on.
///
/// The map has an atlas ground drawn into its own style; the list cannot
/// borrow it — it is a themed surface, light in the light theme — so it gets
/// the same treatment the auth flow uses: the page colour, one off-centre
/// pool of brand light so the panel over it has something to be in front of,
/// and a grain so the fill is not perfectly even (§1.2).
/// It also carries the fade under the floating pills. A list scrolled
/// upwards passes behind them, and they are glass — so without it a province
/// name and the word "Şehir seçin" end up drawn through each other, which is
/// the kind of thing §1.6's "no overflow, no collision" clause exists for.
class _ListBackdrop extends StatelessWidget {
  const _ListBackdrop({
    required this.chromeHeight,
    required this.dockHeight,
    required this.child,
  });

  /// How far down the rail reaches; the fade is that tall.
  final double chromeHeight;

  /// How far up the dock reaches, for the fade at the other end.
  final double dockHeight;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // **The colour and the pool are two boxes, not one.** A BoxDecoration
    // given both a `color` and a `gradient` draws only the gradient — so the
    // first version of this, which set the page colour and a gradient fading
    // to transparent, produced a list with the map showing straight through
    // it. Opaque ground first, light on top of it.
    // Two pools rather than one, in the canvas's own hues, so switching to
    // the list does not switch to a different product. Held still: this one
    // sits behind scrolling type, and a ground that moves under a list is a
    // ground that makes the list hard to read.
    final palette = ProvinceCanvasPalette.of(Theme.of(context).brightness);

    return ColoredBox(
      color: colors.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.85, -0.9),
            radius: 1.35,
            colors: [
              palette.pools.first.colour.withValues(
                alpha: isDark ? 0.26 : 0.30,
              ),
              colors.background.withValues(alpha: 0),
            ],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(1.05, 0.75),
              radius: 1.15,
              colors: [
                palette.pools[1].colour.withValues(
                  alpha: isDark ? 0.20 : 0.24,
                ),
                colors.background.withValues(alpha: 0),
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              const IgnorePointer(child: GrainOverlay(opacity: 0.03, seed: 17)),
              // The fades the chrome sits in — one at each end. Opaque
              // where the rail and the dock are, gone by the time they
              // clear them, so rows arrive from underneath rather than
              // through them. The bottom one is new: without it a province
              // name slid up behind the search pill and the two were drawn
              // through each other, which is what §1.6's "nothing
              // collides" clause is about.
              _ListFade(
                height: chromeHeight,
                colour: colors.background,
                fromTop: true,
              ),
              _ListFade(
                height: dockHeight + AppSpacing.space2,
                colour: colors.background,
                fromTop: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One end of the list, faded into the ground the chrome floats on.
class _ListFade extends StatelessWidget {
  const _ListFade({
    required this.height,
    required this.colour,
    required this.fromTop,
  });

  final double height;
  final Color colour;
  final bool fromTop;

  @override
  Widget build(BuildContext context) => Positioned(
    top: fromTop ? 0 : null,
    bottom: fromTop ? null : 0,
    left: 0,
    right: 0,
    height: height,
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: fromTop ? Alignment.topCenter : Alignment.bottomCenter,
            end: fromTop ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [colour, colour.withValues(alpha: 0)],
            // Solid for three quarters of the band rather than half of it:
            // at half, a row was still legible under the title and read as
            // a second heading.
            stops: const [0.74, 1],
          ),
        ),
      ),
    ),
  );
}

/// While the boundaries are being read off disk.
///
/// Not a spinner (§1.2): the ground is already the colour it will be, and
/// what arrives on top of it is shapes. A ring turning in the middle of an
/// empty screen would say less than the empty screen does.
class _CanvasLoading extends StatelessWidget {
  const _CanvasLoading();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.voidColor,
    child: const SizedBox.expand(),
  );
}

/// When the boundaries cannot be read at all.
///
/// Only reachable if the asset is missing or corrupt, which means a broken
/// build rather than a broken network — but a screen with no answer for it
/// is a screen with a blank state, and §1.6 does not allow one.
class _CanvasError extends StatelessWidget {
  const _CanvasError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      variant: AppEmptyStateVariant.error,
      title: 'Harita açılamadı',
      message:
          'Şehir sınırları okunamadı. Uygulamayı kapatıp yeniden açmak '
          'çoğu zaman yeterli oluyor.',
      actionLabel: 'Yeniden dene',
      onAction: onRetry,
    );
  }
}

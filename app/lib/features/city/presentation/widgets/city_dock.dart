import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/controls/brand_ring.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/city/data/province_outline.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/widgets/province_glyph.dart';
import 'package:citymate/features/city/presentation/widgets/province_result_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The clock behind a select/dismiss's two beats — see
/// `_CityDockState._stage`.
const Duration _kDockStageDuration = Duration(milliseconds: 420);

/// Where the controls row's collapse/expand interval ends, as a fraction of
/// `_kDockStageDuration`. `_Rise`'s own card-content duration is derived
/// from the remainder of this clock (see `_Rise._duration`), so the two can
/// never drift out of sync — editing one edits both.
const double _kDockControlsBreakpoint = 0.42;

/// Everything at the foot of the picker: the field you type in, the matches
/// it finds, and the card a tap on the map opens.
///
/// **Three objects that behave like three objects.** The version before this
/// packed all of it into one slab — search, results and the selection card
/// stacked inside a single rounded rectangle that grew and shrank as its
/// contents changed. It made every state look like the same state, and the
/// slab was so wide and so tall that it read as a drawer rather than as a
/// control on a map.
///
/// Now: a **pill** you type into, a **key** beside it that switches map for
/// list, and — when either has something to say — a **card** that rises
/// above them. The pill and the key never move. The card is the only thing
/// that appears, which is the only thing that has appeared.
///
/// When a province is chosen the pill and the key step aside entirely: the
/// screen has been answered, and a search field under the answer is an
/// invitation to undo it.
class CityDock extends StatefulWidget {
  const CityDock({
    required this.wake,
    required this.controller,
    required this.query,
    required this.results,
    required this.listMode,
    required this.selected,
    required this.onQueryChanged,
    required this.onModeChanged,
    required this.onResultTap,
    required this.onOpen,
    required this.onDismiss,
    super.key,
    this.outline,
  });

  /// Touches on the screen, so the key's lit edge can start again. See
  /// [BrandRing.wake].
  final Listenable wake;

  final TextEditingController controller;
  final String query;
  final List<Province> results;
  final bool listMode;

  /// The province a tap on the map landed on, if any.
  final Province? selected;

  /// Its own shape, once parsed. Null is a state the card is designed for:
  /// the silhouette is an enrichment, not the answer.
  final ProvinceOutline? outline;

  final ValueChanged<String> onQueryChanged;
  final ValueChanged<bool> onModeChanged;
  final void Function(Province province) onResultTap;
  final void Function(Province province) onOpen;
  final VoidCallback onDismiss;

  /// The most of the screen the matches may take.
  static const double _resultsFraction = 0.38;

  @override
  State<CityDock> createState() => _CityDockState();
}

class _CityDockState extends State<CityDock>
    with SingleTickerProviderStateMixin {
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  /// The clock behind the controls row's own half of a select/dismiss.
  ///
  /// **0 is controls shown, 1 is controls collapsed.** The version before
  /// this ran the controls row's arrival as an instant insert against the
  /// card's own independent 260/220ms fade — two timelines, one of them zero
  /// milliseconds long, racing every time a province was chosen or
  /// dismissed. A province the height of the controls row would shove the
  /// still-fading card up the screen for a few frames, because the controls
  /// row is what the bottom-anchored [Column] grows *from*.
  ///
  /// **This does not also drive the card.** An earlier version wrapped the
  /// selection card in a second `Animation` derived from this same
  /// controller, so that the card's own rise would wait for the controls to
  /// finish collapsing first. That broke the moment a dismiss was
  /// interrupted by picking a *different* province before it finished:
  /// redirecting this controller for the new selection also redirected the
  /// still-exiting card's opacity, and a card already fading out would
  /// visibly brighten again mid-fade. [_Rise]'s own switcher already gives
  /// every card its own, independent, never-redirected fade — this
  /// controller only has to keep the controls row honest, and
  /// [_Rise._duration] is derived from the same clock so the two still
  /// finish in step (see that field).
  late final AnimationController _stage = AnimationController(
    vsync: this,
    duration: _kDockStageDuration,
    value: widget.selected == null ? 0 : 1,
  );

  /// How far the controls row has collapsed: 0 shown, 1 hidden. The whole
  /// first [_kDockControlsBreakpoint] of [_stage], so it always finishes
  /// well before a card's own (separately timed) arrival is due.
  late final Animation<double> _controlsAnim = CurvedAnimation(
    parent: _stage,
    curve: const Interval(
      0,
      _kDockControlsBreakpoint,
      curve: Curves.easeOutCubic,
    ),
    reverseCurve: const Interval(
      0,
      _kDockControlsBreakpoint,
      curve: Curves.easeInCubic,
    ),
  );

  @override
  void initState() {
    super.initState();
    _focus.addListener(_handleFocus);
  }

  void _handleFocus() {
    if (!mounted || _focused == _focus.hasFocus) return;
    setState(() => _focused = _focus.hasFocus);
  }

  @override
  void didUpdateWidget(CityDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasChosen = oldWidget.selected != null;
    final isChosen = widget.selected != null;
    if (wasChosen == isChosen) return;
    if (context.reducedMotion) {
      _stage.value = isChosen ? 1 : 0;
    } else if (isChosen) {
      unawaited(_stage.forward());
    } else {
      unawaited(_stage.reverse());
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_handleFocus)
      ..dispose();
    _stage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = context.reducedMotion;
    final chosen = widget.selected;
    final searching = widget.query.trim().isNotEmpty && !widget.listMode;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The card: the one thing on this dock that comes and goes. Its
        // arrival and departure are `_Rise`'s own — see [_Rise._duration] —
        // and never wired to `_stage`, so an interrupted dismiss (a
        // different province picked before the outgoing card finishes
        // fading) can never redirect a card that is already on its way out.
        _Rise(
          still: still,
          child: chosen != null
              ? _Card(
                  key: ValueKey(chosen.slug),
                  child: _Selection(
                    province: chosen,
                    outline: widget.outline,
                    onOpen: widget.onOpen,
                    onDismiss: widget.onDismiss,
                  ),
                )
              : searching
              ? _Card(
                  key: const ValueKey('results'),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ResultsHeader(count: widget.results.length),
                      ProvinceResultList(
                        provinces: widget.results,
                        query: widget.query,
                        onTap: widget.onResultTap,
                        maxHeight:
                            MediaQuery.sizeOf(context).height *
                            CityDock._resultsFraction,
                      ),
                    ],
                  ),
                )
              : const SizedBox(
                  key: ValueKey('nothing'),
                  width: double.infinity,
                ),
        ),
        // The controls: collapse and expand over `_stage`, whose duration is
        // shared with `_Rise`'s own card-content animation (see
        // `_Rise._duration`) so a select or dismiss reads as one motion
        // without the two ever being wired to the same `Animation` — see
        // `_stage`'s doc for why that wiring was the bug. Keyed on
        // `widget.selected` alone, never on the search query, so typing a
        // result and tapping it still cross-fades the results card into the
        // selection card in one gesture (the controls happen to collapse at
        // the same time; that overlap is fine, only the original
        // controls-versus-card race was the bug).
        AnimatedBuilder(
          animation: _stage,
          builder: (context, controls) {
            // Once the collapse has actually finished, the row is taken out
            // of the tree rather than merely shrunk to nothing: a hidden
            // `TextField` is still a `TextField` a screen reader and a
            // widget test can both find.
            if (_stage.status == AnimationStatus.completed) {
              return const SizedBox.shrink();
            }
            return SizeTransition(
              // Grows and shrinks from the bottom edge of its own box — the
              // only alignment that does not, in turn, shove the card above
              // it when the row's height changes.
              axisAlignment: 1,
              sizeFactor: Tween<double>(
                begin: 1,
                end: 0,
              ).animate(_controlsAnim),
              child: controls,
            );
          },
          child: FadeTransition(
            opacity: Tween<double>(begin: 1, end: 0).animate(_controlsAnim),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppSpacing.space1 + 4),
                Row(
                  children: [
                    Expanded(
                      child: SearchPill(
                        controller: widget.controller,
                        focusNode: _focus,
                        focused: _focused,
                        onChanged: widget.onQueryChanged,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.space1 + 2),
                    ViewSwitch(
                      listMode: widget.listMode,
                      onChanged: widget.onModeChanged,
                      wake: widget.wake,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The card, and the way it arrives: up from behind the pill, once.
///
/// **Deliberately its own animation, never `_CityDockState._stage`.** An
/// earlier version derived the card's fade from an `Interval` of `_stage`
/// directly, on the reasoning that one shared clock could not disagree with
/// itself. It could: `_stage` is a single live value, and redirecting it for
/// a *new* selection (picking a different province while the previous
/// card's exit was still playing) redirected every `Animation` derived from
/// it, including the still-exiting card's opacity — which then visibly
/// brightened again mid-fade instead of continuing to zero. `AnimatedSwitcher`
/// gives every entry its own independent `AnimationController` instead, so
/// an outgoing card keeps counting down to zero no matter what a later
/// selection does to `_stage`.
///
/// [_duration] is *derived* from `_stage`'s own duration and breakpoint
/// (`_kDockStageDuration`, `_kDockControlsBreakpoint`) rather than a second,
/// independently hand-picked number: the two controllers are separate, but
/// this keeps their durations from drifting apart, which is what would let
/// the controls row start expanding again while a card is still visibly
/// mid-exit — the original shove bug, back by another name.
class _Rise extends StatelessWidget {
  const _Rise({required this.still, required this.child});

  static final Duration _duration = Duration(
    microseconds:
        (_kDockStageDuration.inMicroseconds * (1 - _kDockControlsBreakpoint))
            .round(),
  );

  final bool still;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: still ? Duration.zero : _duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: AnimatedSwitcher(
        duration: still ? Duration.zero : _duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.bottomCenter,
          children: [...previous, ?current],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.12),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: child,
      ),
    );
  }
}

/// The surface a card is drawn on: one panel, one edge, one shadow.
///
/// Not glass. §10 allows a blur where something genuinely floats over
/// content that has to stay readable through it; here the card is opaque by
/// design — a list of province names half-showing the province names behind
/// it is a worse card, not a richer one — and a blur under an opaque panel
/// is a GPU pass with nothing to show for it.
class _Card extends StatelessWidget {
  const _Card({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.cardLarge),
        border: Border.all(
          color: colors.border.withValues(alpha: isDark ? 0.5 : 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.5)
                : const Color(0xFF122136).withValues(alpha: 0.16),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.cardLarge),
        child: child,
      ),
    );
  }
}

/// The field, as one pill.
///
/// **The brand ring is the focus state, and it is drawn rather than
/// borrowed.** A 1.4 pt border that changes colour is a border that changes
/// colour; a gradient ring around the pill is the same gradient as the
/// button you press next, which is what makes the two read as one product.
/// It is a two-pixel inset, so nothing reflows when it appears.
class SearchPill extends StatelessWidget {
  const SearchPill({
    required this.controller,
    required this.focusNode,
    required this.focused,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final ValueChanged<String> onChanged;

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final still = context.reducedMotion;

    return AnimatedContainer(
      duration: still ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      height: height,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        gradient: focused ? AppGradients.horizontal : null,
        color: focused
            ? null
            : colors.border.withValues(alpha: isDark ? 0.5 : 0.8),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.45)
                : const Color(0xFF122136).withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          if (focused)
            BoxShadow(
              color: AppColors.gradientMid.withValues(alpha: 0.28),
              blurRadius: 22,
              spreadRadius: -4,
            ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Row(
          children: [
            const SizedBox(width: AppSpacing.space2 + 2),
            AnimatedScale(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              scale: focused ? 1.12 : 1,
              curve: Curves.easeOutBack,
              child: Icon(
                AppIcons.search,
                size: 20,
                color: focused ? colors.brand : colors.textTertiary,
              ),
            ),
            const SizedBox(width: AppSpacing.space1 + 4),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: colors.textPrimary,
                ),
                cursorColor: colors.brand,
                cursorRadius: const Radius.circular(2),
                decoration: InputDecoration(
                  isDense: true,
                  // **Every one of these, not just `border`.** The app's
                  // `inputDecorationTheme` fills its fields and draws them a
                  // rounded outline, which is right on a form and wrong
                  // inside a pill that is already a field: it printed a
                  // second, smaller rounded box around the hint, so the
                  // search bar read as a box inside a box.
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  hintText: 'İl arayın',
                  hintStyle: AppTextStyles.bodyLarge.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                if (value.text.isEmpty) {
                  return const SizedBox(width: AppSpacing.space2);
                }
                return Semantics(
                  button: true,
                  label: 'Aramayı temizle',
                  child: InkWell(
                    onTap: () {
                      controller.clear();
                      onChanged('');
                    },
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: Icon(
                        AppIcons.clearSearch,
                        size: 18,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Map or list, as one key beside the field.
///
/// **The lit ring is the auth flow's, and it says the same thing here.** A
/// map fills the screen behind these two controls, and a plain hairline on
/// a plain surface is what a map makes disappear. The brand edge with a
/// light moving in it says "this is a control" at a glance, which is the
/// job the border was failing at.
///
/// **It shows where it goes, and says so in a word.** An icon that toggles
/// reads correctly to whoever built it and as a coin-flip to everyone else;
/// a two-seat segmented control says it plainly but wants ninety-two points
/// of a screen whose subject is underneath it. One key, carrying the icon of
/// the view it opens and that view's name under it, is the size of the first
/// and as unambiguous as the second.
class ViewSwitch extends StatelessWidget {
  const ViewSwitch({
    required this.listMode,
    required this.onChanged,
    super.key,
    this.wake,
  });

  final bool listMode;
  final ValueChanged<bool> onChanged;

  /// Touches on the screen, so the lit edge can start again. See
  /// [BrandRing.wake].
  final Listenable? wake;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final still = context.reducedMotion;

    // What it opens, never what you are already in.
    final goingToList = !listMode;
    final label = goingToList
        ? 'Liste görünümüne geç'
        : 'Harita görünümüne geç';

    return Semantics(
      button: true,
      container: true,
      // The word printed on the key is the same word the label says, and a
      // screen reader announcing "Liste görünümüne geç, liste" is reading
      // the key twice.
      excludeSemantics: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          onChanged(goingToList);
        },
        child: BrandRing(
          borderRadius: BorderRadius.circular(AppRadii.control + 4),
          width: 1.6,
          dwell: const Duration(seconds: 14),
          wake: wake,
          child: Container(
            width: 64,
            height: SearchPill.height,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.control + 4),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.45)
                      : const Color(0xFF122136).withValues(alpha: 0.14),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(scale: animation, child: child),
              ),
              child: Column(
                key: ValueKey(goingToList),
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    goingToList ? AppIcons.viewList : AppIcons.viewMap,
                    size: 19,
                    color: colors.textPrimary,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    goingToList ? 'LİSTE' : 'HARİTA',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textTertiary,
                      fontSize: 9,
                      letterSpacing: 0.9,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The line above the matches: how many, and nothing else.
class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space2 + 6,
        AppSpacing.space2,
        AppSpacing.space2,
        AppSpacing.half,
      ),
      child: Row(
        children: [
          Text(
            count == 0 ? 'Eşleşme yok' : '$count il',
            style: AppTextStyles.labelSmall.copyWith(
              color: colors.textTertiary,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// What the card becomes when a province is tapped.
///
/// Built around the plate code, because it is the identifier every Turkish
/// driver already reads without a caption, and around the province's own
/// outline, because a tap on this map lands on a three-millimetre shape and
/// the fastest way to confirm which one is to show it.
class _Selection extends StatelessWidget {
  const _Selection({
    required this.province,
    required this.outline,
    required this.onOpen,
    required this.onDismiss,
  });

  final Province province;
  final ProvinceOutline? outline;
  final void Function(Province province) onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shape = outline;
    final open = province.isOpen;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space2 + 4,
        AppSpacing.space2,
        AppSpacing.space2 - 4,
        AppSpacing.space2 + 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      province.id,
                      style: AppTextStyles.displayLarge.copyWith(
                        color: colors.textPrimary,
                        fontSize: 38,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.space1 + 4),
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
              Semantics(
                button: true,
                label: 'Kapat',
                child: InkWell(
                  onTap: onDismiss,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      AppIcons.clearSearch,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space1),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (shape != null) ...[
                ProvinceGlyph(
                  outline: shape,
                  colour: open ? colors.brand : colors.textTertiary,
                  size: 52,
                ),
                const SizedBox(width: AppSpacing.space2),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatusChip(open: open),
                    const SizedBox(height: AppSpacing.space1),
                    Text(
                      open
                          ? 'İşletmeler, ulaşım ve şu an açık olanlar bu '
                                'şehirde hazır.'
                          : 'Bu ili henüz açmadık. Hazır olduğunda burada '
                                'görünecek.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2 - 4),
            ],
          ),
          if (open) ...[
            const SizedBox(height: AppSpacing.space2),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.space2 - 4),
              // No province name in the label, on purpose. Turkish suffixes
              // follow vowel harmony — Mersin'e, Adana'ya, İstanbul'a — so
              // "${name}'e gir" is wrong for most of the 81. The name is on
              // the card already; the button only has to say what happens.
              child: EnterButton(
                label: 'Bu şehri aç',
                onPressed: () => onOpen(province),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Open, or not yet — as a word, where there is room to say it precisely.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = open ? colors.success : colors.textTertiary;

    return Container(
      padding: const EdgeInsets.fromLTRB(9, 4, 11, 4),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Text(
        open ? 'Açık' : 'Yakında',
        style: AppTextStyles.labelSmall.copyWith(color: tone),
      ),
    );
  }
}

/// The one button on this screen, and the only thing that shines.
///
/// A light sweeps across it once when it arrives and then stops. The sweep is
/// the CSS "shine button" every component gallery ships, cut down to a single
/// pass: on a screen with exactly one action, one pass points at it, and a
/// loop would go on pointing at it forever (§1.5 — nothing here runs a frame
/// once the user has arrived).
class EnterButton extends StatefulWidget {
  const EnterButton({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  State<EnterButton> createState() => _EnterButtonState();
}

class _EnterButtonState extends State<EnterButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _pressed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reducedMotion) {
      _shine.value = 1;
    } else {
      unawaited(_shine.forward());
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final still = context.reducedMotion;

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          unawaited(HapticFeedback.mediumImpact());
          widget.onPressed();
        },
        child: AnimatedScale(
          duration: still ? Duration.zero : const Duration(milliseconds: 120),
          scale: _pressed && !still ? 0.98 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppGradients.horizontal,
              borderRadius: BorderRadius.circular(AppRadii.control),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gradientBottom.withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.control),
              child: Stack(
                children: [
                  SizedBox(
                    height: 54,
                    width: double.infinity,
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.label,
                            style: AppTextStyles.bodyLarge
                                .copyWith(color: colors.onBrand)
                                .weighted(FontWeight.w800),
                          ),
                          const SizedBox(width: AppSpacing.space1),
                          Icon(
                            AppIcons.proceed,
                            size: 19,
                            color: colors.onBrand,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!still)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _shine,
                          builder: (context, _) {
                            if (_shine.isCompleted) {
                              return const SizedBox.shrink();
                            }
                            final t = Curves.easeInOut.transform(_shine.value);
                            return FractionallySizedBox(
                              widthFactor: 0.35,
                              alignment: Alignment(-1.6 + 3.2 * t, 0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.white.withValues(alpha: 0),
                                      Colors.white.withValues(alpha: 0.28),
                                      Colors.white.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_header_band.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The shell every auth screen sits in: a brand plate at the top, and the
/// form on a sheet rising into it.
///
/// Four earlier versions are worth recording, because each failed for its
/// own reason and this one exists to avoid all four.
///
/// 1. Glass cards over a coloured mesh, everywhere. Body text sat on the
///    moving field itself and stopped being comfortable to read.
/// 2. A flat opaque page with a small coloured band at the top. Readable,
///    and with no presence at all.
/// 3. A tall solid-blue hero with a white sheet rising into it. Better, but
///    it was the same blue block on every screen.
/// 4. One glass panel floating in the middle of a full-screen drifting
///    colour mesh. This is the one that lasted longest and it was the
///    furthest from the product: five pastel blobs that belong to no
///    particular app, colour used as pure decoration against §10's "renk
///    veridir, süs değildir", a pane of glass with nothing behind it worth
///    refracting, a second pane of glass inside the first for the mark,
///    every block on the screen centred against §1.2, and a form that
///    scrolled.
///
/// What is here now is the surface §10 actually describes: the brand
/// gradient in the top band of the sign-in and sign-up screens, carrying
/// the product's own transit lines, with the form on an opaque sheet.
/// Version 3's failure is answered by [AuthBandScene] — the band is a
/// different fragment of the network on each screen rather than the same
/// blue block — and version 4's by there being no glass on this screen at
/// all, because nothing here floats over anything.
///
/// Four guarantees per screen:
///
/// * **One screen.** The form is not in a page-length scroll view. It gets
///   the whole area under the band, the footer is pinned to the bottom of
///   the sheet, and on every device above the §1.9 hardware floor the whole
///   thing fits without moving. Scrolling is a fallback that engages only
///   when it genuinely cannot — a 320px screen, or an enlarged text scale —
///   because clipping a consent checkbox is not an acceptable alternative.
/// * **Keyboard.** The band folds to a rail on focus, which is what makes
///   the first guarantee survive a keyboard being open. See
///   [AuthHeaderBand].
/// * **Line length.** The sheet's contents are capped at 460 logical pixels
///   and centred within it on a wide screen.
/// * **Escape.** Every auth screen can be left, in both band states.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.scene = AuthBandScene.waypoint,
    this.onBack,
    this.secondary,
    this.footer,
    this.footnote,
    this.trailing,
  });

  final String title;

  /// One plain sentence saying what this screen is for. Auth screens are
  /// where people are most likely to be unsure, and a title alone rarely
  /// answers "what happens if I do this".
  final String subtitle;

  final List<Widget> children;

  /// Which fragment of the transit network the band draws.
  final AuthBandScene scene;

  /// Null means "use the normal back behaviour". Screens that need to leave
  /// the auth flow entirely — a code screen opened straight from a deep
  /// link with nothing to pop — pass their own.
  final VoidCallback? onBack;

  /// The other ways in — the "veya" rule and the method buttons — held at
  /// the bottom of the sheet with the footer rather than trailing the form.
  ///
  /// **Because sign-in is short and the sheet is not.** Appended to the
  /// form, the method row ended half way up a tall phone with about 380px
  /// of empty surface under it and the switch-flow line stranded at the
  /// very bottom: one block floating in a void rather than a composition.
  /// Moved down here it makes the sheet read as two groups — *fill this in*
  /// at the top, *or do one of these instead* at the bottom — and the empty
  /// space becomes the gap between them, which is what space is for. On a
  /// form long enough to fill the sheet, sign-up's, this changes nothing:
  /// there is no slack left to distribute.
  final Widget? secondary;

  /// Pinned to the bottom of the sheet: the switch-flow link ("Hesabınız
  /// yok mu? Kayıt olun"). Pinned rather than appended so it keeps its
  /// place at the foot of the screen when the form above it is short, which
  /// is the common case, and stays reachable when it is not.
  final Widget? footer;

  /// An extra line under the footer. Only sign-up uses it, for the
  /// encryption note — the screen where somebody is handing over data for
  /// the first time is the one place that sentence earns its space.
  final Widget? footnote;

  /// Top-right action on the band.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onBackPressed = onBack ?? () => Navigator.of(context).maybePop();

    // The one input that drives the fold. Read here rather than inside the
    // band so the sheet and the band always agree about which state they
    // are in within a single frame.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final viewportHeight = MediaQuery.sizeOf(context).height;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Light glyphs in **both** themes, and that is not an oversight. The
      // status bar sits on the band, the band is a deep blue whichever
      // theme is on, and following the theme here put dark platform glyphs
      // on a dark blue in light mode.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: colors.surface,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colors.surface,
        body: Column(
          children: [
            AuthHeaderBand(
              scene: scene,
              title: title,
              subtitle: subtitle,
              onBack: onBackPressed,
              // Folded by a short screen as well as by the keyboard. §1.9
              // asks for the rich version to step down on hardware that
              // cannot carry it, and 210px of picture is not affordable on
              // a 568px-tall screen — it leaves the form a third of the
              // page. The threshold sits just above that size and below
              // every phone in the product's stated target range, so the
              // full band is what an actual user sees.
              compact: keyboardOpen || viewportHeight < 600,
              trailing: trailing,
            ),
            Expanded(
              child: _FormSheet(
                secondary: secondary,
                footer: footer,
                footnote: footnote,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormSheet extends StatelessWidget {
  const _FormSheet({
    required this.children,
    required this.secondary,
    required this.footer,
    required this.footnote,
  });

  final List<Widget> children;
  final Widget? secondary;
  final Widget? footer;
  final Widget? footnote;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
        boxShadow: [
          BoxShadow(
            // Cast upward, into the band. §10 separates a surface from its
            // ground with a soft shadow in light and a hairline in dark;
            // against a saturated blue a hairline would read as a drawn
            // line, so both themes take the shadow and the dark one is
            // simply deeper.
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              // **The whole sheet is one scroll view, and the footer is
              // inside it.** The obvious arrangement — an Expanded scroll
              // region with the footer pinned under it as a sibling — is
              // the one that was here first, and it overflows: a Column
              // hands Expanded whatever is left after its fixed children,
              // and when the footer is taller than the space available
              // "whatever is left" is negative. On a 320px screen at an
              // enlarged text scale that is a real case, and the result is
              // a black-and-yellow bar rather than a scrollbar.
              //
              // `spaceBetween` over a minimum height is what pins the
              // footer instead. Given more room than it needs the Column
              // grows to the viewport and pushes the two blocks apart —
              // form at the top, footer against the bottom, no scrolling.
              // Given less, it grows past the viewport and the scroll view
              // takes over. Nothing is ever clipped and no screen size is
              // special-cased.
              //
              // Deliberately not `IntrinsicHeight` + `Spacer`, which is the
              // other way to write this: the code screen puts a
              // `LayoutBuilder` in the form (the OTP boxes measure
              // themselves), and a LayoutBuilder inside an IntrinsicHeight
              // throws outright — "LayoutBuilder does not support returning
              // intrinsic dimensions".
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  // Clamping rather than bouncing: a form that springs when
                  // there is nothing to scroll reads as broken.
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.space3,
                            AppSpacing.space3 + AppSpacing.half,
                            AppSpacing.space3,
                            AppSpacing.space2,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Staggered rather than all at once: the form
                              // assembles as the sheet settles, so the
                              // entrance reads as one movement.
                              for (var i = 0; i < children.length; i++)
                                _StaggeredEntry(index: i, child: children[i]),
                            ],
                          ),
                        ),
                        // **Three tiers, not two.** Grouping the methods
                        // with the footer left sign-in — two fields and a
                        // button — with the form against the top of the
                        // sheet and 400px of untouched surface between it
                        // and everything else. Given its own tier the
                        // method row sits between the two, the slack is
                        // split into two ordinary gaps instead of one hole,
                        // and the sheet reads as what it is: fill this in,
                        // or use one of these, or you are on the wrong
                        // screen. On a form long enough to fill the sheet
                        // there is no slack to divide and this changes
                        // nothing.
                        if (secondary != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.space3,
                              vertical: AppSpacing.space2,
                            ),
                            child: secondary,
                          ),
                        if (footer != null || footnote != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.space3,
                              AppSpacing.half,
                              AppSpacing.space3,
                              AppSpacing.space2,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ?footer,
                                if (footnote != null) ...[
                                  const SizedBox(height: AppSpacing.half),
                                  footnote!,
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades and lifts one form row into place, offset by its position.
///
/// Each row waits 55ms longer than the one above it, capped so a long form
/// does not end up with a visibly late last field. Skipped entirely under
/// reduced motion — an entrance animation is exactly what that setting is
/// asking to be spared.
class _StaggeredEntry extends StatefulWidget {
  const _StaggeredEntry({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_StaggeredEntry> createState() => _StaggeredEntryState();
}

class _StaggeredEntryState extends State<_StaggeredEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  bool _started = false;
  Timer? _delayTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    final delay = Duration(
      milliseconds: 80 + (widget.index * 55).clamp(0, 400),
    );
    // A Timer, not Future.delayed: a bare delayed Future has no cancel, so
    // if a screen is popped mid-stagger the callback still fires into a
    // disposed State later, and the pending timer alone fails the test
    // harness's "no leftover work" invariant.
    _delayTimer = Timer(delay, () {
      if (mounted) unawaited(_controller.forward());
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 16),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

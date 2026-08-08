import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/components/backdrop/transit_flow.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The shell every auth screen sits in.
///
/// It exists to make three things impossible to get wrong per screen:
///
/// * **Keyboard.** The body scrolls and the bottom padding tracks
///   `viewInsets`, so a focused field is never left under the keyboard
///   (§1.6 item 7). Sign-up has six fields on a 5" phone — this is not
///   hypothetical.
/// * **Line length.** Content is capped at 420 logical pixels and centred,
///   so a form on a tablet does not stretch into a single unreadable line.
/// * **Escape.** Every auth screen can be left. A screen you can enter and
///   not leave is the most common way an auth flow traps someone.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.onBack,
    this.footer,
  });

  final String title;

  /// One plain sentence saying what this screen is for. Auth screens are
  /// where people are most likely to be unsure, and a title alone rarely
  /// answers "what happens if I do this".
  final String subtitle;

  final List<Widget> children;

  /// Null means "use the normal back behaviour". Screens that need to
  /// leave the auth flow entirely — verify-email, opened straight from a
  /// deep link with nothing to pop — pass their own.
  final VoidCallback? onBack;

  /// Pinned under the scroll area, above the keyboard. Holds the
  /// switch-flow link ("Hesabın yok mu? Kayıt ol") so it stays reachable
  /// without scrolling past the form.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    // The band shrinks rather than scrolling away when the keyboard opens,
    // so the form gains room without the header jumping out of view.
    final headerHeight = bottomInset > 0 ? 104.0 : 216.0;

    return Scaffold(
      backgroundColor: AppGradients.vertical.colors.last,
      body: Column(
        children: [
          _BrandHeader(
            height: headerHeight,
            showWordmark: bottomInset == 0,
            onBack: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadii.sheet),
                ),
              ),
              child: Column(
                children: [
                  Expanded(
                    // Short forms centre; long ones scroll from the top.
                    // Sign-in has three controls, and pinned to the top it
                    // left the lower half of the screen empty, which reads
                    // as unfinished rather than deliberately sparse.
                    //
                    // SliverFillRemaining(hasScrollBody: false) rather than
                    // a hand-rolled ConstrainedBox(minHeight) + Center: that
                    // combination looked correct on paper but did not
                    // actually centre on device, and a sliver built for
                    // exactly this case is less to get subtly wrong.
                    child: CustomScrollView(
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.space3,
                              AppSpacing.space4,
                              AppSpacing.space3,
                              AppSpacing.space4 + bottomInset,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 420,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      title,
                                      style: AppTextStyles.heading.copyWith(
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.space1),
                                    Text(
                                      subtitle,
                                      style: AppTextStyles.body.copyWith(
                                        color: colors.textSecondary,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.space4),
                                    // Staggered rather than all at once
                                    // (§1.5): the form assembles itself as
                                    // the sheet settles, which is what makes
                                    // the entrance read as one movement
                                    // instead of a screen appearing fully
                                    // formed.
                                    for (var i = 0; i < children.length; i++)
                                      _StaggeredEntry(
                                        index: i,
                                        child: children[i],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (footer != null)
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.space3,
                          0,
                          AppSpacing.space3,
                          AppSpacing.space2,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: footer,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The brand block every auth screen opens on.
///
/// Three layers: the brand colour, the flowing transit band, and a scrim.
/// The scrim exists because the transit palette is bright on purpose — §10
/// gives each mode a colour so a user can identify it at a glance — and
/// bright lines directly under a wordmark and a back arrow would fight
/// them. Fading the band towards the bottom also gives the sheet below
/// something to sit against instead of a hard edge.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader({
    required this.height,
    required this.showWordmark,
    required this.onBack,
  });

  final double height;

  /// Hidden while the keyboard is up: at that point the header is a strip,
  /// and a wordmark squeezed into it reads as a mistake.
  final bool showWordmark;

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The signature sweep, read straight off the mark: light
          // cyan-blue crown to royal-blue point. Constant across both
          // themes — see AppColors' brand-doc for why.
          const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.vertical)),
          TransitFlow(height: height),
          const GrainOverlay(),
          // A black vignette, not a brand-coloured one: the fill under it
          // is now a gradient with three different stops, and a scrim
          // tinted to any single one of them would visibly mismatch the
          // stop it sits over. Black darkens the same way regardless.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.fromRGBO(0, 0, 0, 0.32),
                  Color.fromRGBO(0, 0, 0, 0.02),
                  Color.fromRGBO(0, 0, 0, 0.38),
                ],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.space1),
                  child: GlassSurface(
                    borderRadius: AppRadii.pill,
                    child: IconButton(
                      onPressed: onBack,
                      icon: const Icon(AppIcons.back),
                      color: colors.onBrand,
                      tooltip: 'Geri',
                    ),
                  ),
                ),
                if (showWordmark)
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.space3,
                        0,
                        AppSpacing.space3,
                        AppSpacing.space3,
                      ),
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/brand/mark.png',
                            width: 34,
                            height: 34,
                          ),
                          const SizedBox(width: AppSpacing.half + AppSpacing.half),
                          // Flexible, not a bare Text: at 1.3x text scale on
                          // a 320px phone the wordmark alone overflowed the
                          // row by 12px. FittedBox scales the whole thing
                          // down together rather than wrapping "Mate" onto
                          // its own line, which read as broken, not sparse.
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'CityMate',
                                style: AppTextStyles.display.copyWith(
                                  color: colors.onBrand,
                                  fontSize: 30,
                                ),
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
        ],
      ),
    );
  }
}

/// Fades and lifts one form row into place, offset by its position.
///
/// Each row waits 60ms longer than the one above it, capped so a long form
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
      milliseconds: 90 + (widget.index * 60).clamp(0, 420),
    );
    // A Timer, not Future.delayed: a bare delayed Future has no cancel, so
    // if a screen is popped mid-stagger (a form can be left in under 400ms)
    // the callback still fires into a disposed State later. The mounted
    // check made that harmless in practice, but the pending timer alone
    // fails the test harness's "no leftover work" invariant, and a leftover
    // timer is a leftover timer whether or not this particular one was
    // dangerous.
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
            offset: Offset(0, (1 - t) * 18),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

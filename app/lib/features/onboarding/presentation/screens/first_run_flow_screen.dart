import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/onboarding/application/onboarding_controller.dart';
import 'package:citymate/features/onboarding/domain/onboarding_slide.dart';
import 'package:citymate/features/onboarding/presentation/widgets/onboarding_field.dart';
import 'package:citymate/features/onboarding/presentation/widgets/permission_preview.dart';
import 'package:citymate/features/onboarding/presentation/widgets/premium_offer.dart';
import 'package:citymate/features/onboarding/presentation/widgets/slide_artwork.dart';
import 'package:citymate/features/onboarding/presentation/widgets/theme_preview_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

/// The whole first-run experience, as one screen with an internal
/// [PageView].
///
/// Three informational slides, a theme choice, two permission-priming
/// pages, then the sign-in/sign-up/guest choice — seven pages, one flow.
/// Kept as a single route because every page shares one job (get a
/// first-time guest to their first real screen with informed consent
/// along the way) and none of them is independently linkable.
///
/// The theme step is here rather than only in Settings because the app
/// ships light-first and the choice is cheap to make once, at the moment
/// someone first sees the product, and expensive to discover later. It is
/// a real choice, not a preference to infer: the map is this app's main
/// surface and which ground it sits on is a taste question no default
/// answers for everyone.
///
/// Every page carries a title, one sentence, and the thing that page is
/// for — nothing else. Two rounds of trimming got it there: a counter
/// above each title ("01 / 03") sat directly under a progress bar already
/// saying the same thing, and a grid of tiles quoting business counts,
/// menu prices and a list of category names put the product's smallest
/// details on its first screen. Both were removed rather than restyled.
///
/// What each intro slide carries now is one [SlideArtwork] — a full-bleed
/// drawing, a different one per slide, of the thing that slide is about.
/// It is the hero, it takes all the space that is left, and it is the
/// reason none of these pages ends in a block of empty screen.
///
/// Shown exactly once per install ([OnboardingController] persists that),
/// and never to a returning signed-in user; the router checks auth state
/// before this screen is reached.
class FirstRunFlowScreen extends ConsumerStatefulWidget {
  const FirstRunFlowScreen({super.key});

  @override
  ConsumerState<FirstRunFlowScreen> createState() => _FirstRunFlowScreenState();
}

enum _StepKind {
  intro,
  theme,
  notificationPermission,
  locationPermission,
  premium,
  choice,
}

class _FirstRunFlowScreenState extends ConsumerState<FirstRunFlowScreen> {
  late final PageController _pageController = PageController()
    ..addListener(_onScroll);
  int _page = 0;

  /// Fractional position, so the ribbon behind the pages tracks a drag as
  /// it happens rather than jumping when the page settles.
  double _offset = 0;

  void _onScroll() {
    final page = _pageController.hasClients ? (_pageController.page ?? 0) : 0.0;
    if ((page - _offset).abs() < 0.001) return;
    setState(() => _offset = page);
  }

  static final List<_StepKind> _steps = [
    for (final _ in onboardingSlides) _StepKind.intro,
    _StepKind.theme,
    _StepKind.notificationPermission,
    _StepKind.locationPermission,
    // Last thing before the account choice, which is where a paywall
    // belongs: after someone has seen what the product is and agreed to
    // let it notify them, and before they are asked to commit to
    // anything. Asking for money on slide two would be asking a stranger.
    _StepKind.premium,
    _StepKind.choice,
  ];

  static const List<CityStory> _stories = [
    CityStory.discover,
    CityStory.transit,
    CityStory.offline,
    CityStory.assistant,
  ];

  /// Runs while the last slide settles, before its button appears.
  Timer? _startDelay;

  /// Null until the theme step is answered. That step starts with nothing
  /// selected on purpose (see [_ThemePage]), so the flow has to know
  /// whether an answer exists before it will let anyone past it.
  ThemeMode? _pickedTheme;

  bool _startVisible = false;

  @override
  void dispose() {
    _startDelay?.cancel();
    _pageController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  /// The last slide's button arrives a couple of seconds after the slide
  /// does, rather than with it.
  ///
  /// The slides are meant to be looked at, and a primary button present
  /// from the first frame is an instruction to stop looking. Let the city
  /// draw itself, then offer the way on — by which point the person has
  /// either read the slide or is already reaching to swipe, and neither
  /// is interrupted.
  /// Takes the theme choice. The step does not leave on its own.
  ///
  /// **The button appears once there is an answer, and waits.** Moving on
  /// automatically after a couple of seconds took the decision away at
  /// the exact moment someone was looking at the result of it, and left
  /// no way to change their mind except to be fast. The theme applies
  /// instantly; leaving is a separate, deliberate press.
  void _pickTheme(ThemeMode mode) => setState(() => _pickedTheme = mode);

  void _onPageSettled(int page) {
    _startDelay?.cancel();
    setState(() {
      _page = page;
      _startVisible = false;
    });
    if (page != onboardingSlides.length - 1) return;
    _startDelay = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _startVisible = true);
    });
  }

  Future<void> _goTo(int page) async {
    await _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _next() async {
    if (_page < _steps.length - 1) await _goTo(_page + 1);
  }

  /// Requests a real OS permission, but never lets a plugin failure (a
  /// platform channel that did not bind — the situation in a widget test,
  /// and occasionally a very old OEM ROM) stop the flow. Denial and
  /// failure are handled identically: the app has to work either way, so
  /// there is nothing to branch on beyond "did we ask".
  Future<void> _requestPermission(Permission permission) async {
    try {
      // Bounded, because the flow must not depend on the platform
      // answering. A channel that never replies — an unbound plugin, an
      // OEM ROM that swallows the request — would otherwise leave the
      // person on this page with a button that appears to do nothing.
      await permission.request().timeout(const Duration(seconds: 5));
    } on Object {
      // Deliberately swallowed — see doc comment.
    }
    if (mounted) await _next();
  }

  /// In-app purchases are not wired yet — that is Sürüm 2 (§14) and it
  /// needs store products configured before a single line of it can be
  /// honest. §1.6 forbids a button that does nothing when pressed, so this
  /// one answers instead of failing silently, and the free path beside it
  /// works fully.
  void _explainStoreNotReady(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Premium henüz satışta değil. Şimdilik ücretsiz sürümle '
            'devam edebilirsiniz; hazır olduğunda ayarlardan '
            'başlatabileceksiniz.',
          ),
        ),
      );
  }

  Future<void> _finish(String destination) async {
    if (ref.read(onboardingControllerProvider)) return;
    final messenger = ScaffoldMessenger.of(context);
    // Marking the flow complete refreshes the router. Set the chosen route
    // in the same turn, before that refresh can send a guest to the picker.
    final saved = ref
        .read(onboardingControllerProvider.notifier)
        .markCompleted();
    context.go(destination);

    if (!await saved && messenger.mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Tercihiniz kaydedilemedi. Tanıtım tekrar gösterilebilir.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // One ground under every step, slides included: a dot grid with
          // a dashed route through it and two brand lights that drift as
          // the pages move. The flow used to change character halfway
          // through, when the slides' ribbon stopped and the steps after
          // them sat on a bare mesh.
          OnboardingField(page: _offset, pageCount: _steps.length),
          // The last two steps are the ones whose bottom half is *text*
          // rather than buttons — a handwritten note, three legal links
          // and two price captions on the paywall; a plain-text way out on
          // the page after it — and that is exactly where the ground draws
          // its skyline. Line art running through small type is the one
          // place this field stops being scenery and starts being noise.
          //
          // So the ground sinks under them instead of the text being moved
          // off it: a gradient of the page colour, transparent where the
          // comparison table still wants a background and solid by the
          // time it reaches the terms. Nothing is boxed, nothing moves —
          // the city simply fades out under the part you have to read.
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: switch (_steps[_page]) {
                _StepKind.premium || _StepKind.choice => 1,
                _ => 0,
              },
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOut,
              child: const _GroundScrim(),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.space2),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    // **Swipeable across the intro slides, locked after
                    // them.** Those three are a set of slides and people
                    // swipe slides without being told to. Everything from
                    // the theme step on asks for a decision or a
                    // permission, and a wizard you can swipe past is a
                    // wizard whose steps can be skipped by accident. The
                    // last intro slide still swipes forward, so the
                    // gesture carries you into the flow and then stops.
                    // **Swipe moves between the slides and stops there.**
                    // The three slides are a set, and people swipe slides
                    // without being told to. Everything after them asks
                    // for a decision or a permission, and a wizard you can
                    // swipe into is a wizard whose steps get skipped by
                    // accident — so the last slide hands over with a
                    // button instead of a gesture.
                    physics: _page < onboardingSlides.length - 1
                        ? const BouncingScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    onPageChanged: _onPageSettled,
                    children: [
                      for (var i = 0; i < onboardingSlides.length; i++)
                        _IntroPage(
                          slide: onboardingSlides[i],
                          story: _stories[i],
                          // The city draws itself on arrival, and a
                          // PageView builds all its children up front —
                          // so each has to be told when it is the one
                          // being looked at.
                          active: _page == i,
                        ),
                      _ThemePage(
                        picked: _pickedTheme,
                        onPick: _pickTheme,
                      ),
                      _PermissionPage(
                        icon: AppIcons.notification,
                        title: 'Randevunuzu kaçırmayın',
                        body:
                            'Randevu hatırlatmaları, nöbetçi eczane uyarıları '
                            've yorumlarınıza gelen yanıtlar için bildirim '
                            'gönderelim.',
                        reasons: const [
                          'Randevudan önce hatırlatma',
                          'Gece nöbetçi eczane uyarısı',
                          'Yorumunuza gelen yanıt',
                        ],
                        allowLabel: 'Bildirimlere izin verin',
                        preview: const NotificationPreview(),
                        onAllow: () =>
                            _requestPermission(Permission.notification),
                      ),
                      _PermissionPage(
                        icon: AppIcons.location,
                        title: 'Size en yakınını bulun',
                        body:
                            'Konumunuzla en yakın eczaneyi, durağı ve '
                            'işletmeleri gösterebiliriz. İstediğiniz zaman '
                            'kapatabilirsiniz.',
                        reasons: const [
                          'Yakınınızdaki açık işletmeler',
                          'Size en yakın durak',
                          'Konum geçmişin sunucuda tutulmaz',
                        ],
                        allowLabel: 'Konuma izin verin',
                        preview: const LocationPreview(),
                        onAllow: () => _requestPermission(Permission.location),
                      ),
                      const _PremiumPage(),
                      const _ChoicePage(),
                    ],
                  ),
                ),
                // Every page's primary control lives here, outside the
                // PageView, so it sits in the same place on all seven
                // steps and no page has to find room for it in its own
                // layout. The final page's three buttons used to be inside
                // the page body, where a 390x844 phone pushed the last one
                // off the bottom of the screen.
                // **Three dots, not seven.** They belong to the slides,
                // which is the only stretch you swipe; the steps after
                // them are a sequence you are taken through, and counting
                // those out turned an introduction into a form with a
                // progress bar. Off entirely once the slides are done.
                if (_steps[_page] == _StepKind.intro) ...[
                  _PageDots(page: _page, pageCount: onboardingSlides.length),
                  const SizedBox(height: AppSpacing.space2),
                ] else
                  const SizedBox(height: AppSpacing.space2 + 7),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.space3,
                    0,
                    AppSpacing.space3,
                    // The paywall carries a terms row below its buttons,
                    // which already sits off the bottom edge; the flow's
                    // usual inset under it would be a second margin.
                    _steps[_page] == _StepKind.premium
                        ? AppSpacing.space1
                        : AppSpacing.space3,
                  ),
                  child: switch (_steps[_page]) {
                    // **A button on the last slide only.** The first two
                    // are promises with nothing to decide on, and a
                    // full-width primary button on each is an instruction
                    // where none is needed; the reserved height keeps the
                    // page from jumping when the real button arrives. The
                    // third is where the introduction ends, so that is
                    // where the flow asks to begin.
                    _StepKind.intro => SizedBox(
                      height: 52,
                      child: AnimatedSlide(
                        offset: Offset(0, _startVisible ? 0 : 0.4),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: _startVisible ? 1 : 0,
                          duration: const Duration(milliseconds: 420),
                          child: IgnorePointer(
                            ignoring: !_startVisible,
                            child: AppButton(
                              label: 'Hadi başlayalım',
                              trailingIcon: AppIcons.proceed,
                              onPressed: _next,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Appears once the question has an answer, the same
                    // way the last slide's button does. The reserved
                    // height keeps the page from jumping.
                    _StepKind.theme => SizedBox(
                      height: 52,
                      child: AnimatedSlide(
                        offset: Offset(0, _pickedTheme == null ? 0.4 : 0),
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: _pickedTheme == null ? 0 : 1,
                          duration: const Duration(milliseconds: 380),
                          child: IgnorePointer(
                            ignoring: _pickedTheme == null,
                            child: AppButton(
                              label: 'Devam edin',
                              trailingIcon: AppIcons.proceed,
                              onPressed: _next,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // The permission pages carry their own allow/skip pair
                    // inside the page, because the wording of both depends
                    // on which permission it is. The reserved height stops
                    // the content jumping as they swap.
                    _StepKind.notificationPermission ||
                    _StepKind.locationPermission => const SizedBox(
                      height: 52,
                    ),
                    _StepKind.premium => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // **Price and button are pinned; the comparison
                        // scrolls.** Ten feature rows and a crest do not
                        // fit above two price cards on a normal phone, and
                        // the version that tried showed half a price on
                        // arrival — the one thing on a paywall that must
                        // never be cut. A table that scrolls its last row
                        // reads as a list; a price cut in half reads as a
                        // broken screen.
                        const PremiumPlans(),
                        const SizedBox(height: AppSpacing.space1 + 2),
                        const PremiumTrialNote(),
                        const SizedBox(height: AppSpacing.half + 2),
                        AppButton(
                          label: '7 gün ücretsiz deneyin',
                          trailingIcon: AppIcons.proceed,
                          onPressed: () => _explainStoreNotReady(context),
                        ),
                        // Plain text, not a second filled button. The free
                        // app is the product (§8); this is the option most
                        // people take and it should not look like the
                        // consolation prize.
                        //
                        // Held at the 44px touch floor rather than the
                        // button's usual 52: three stacked controls each
                        // carrying their own padding left this corner
                        // looking like three separate decisions with air
                        // between them, when it is one decision with two
                        // ways out.
                        SizedBox(
                          height: 44,
                          child: AppButton(
                            label: 'Ücretsiz devam edin',
                            variant: AppButtonVariant.text,
                            onPressed: _next,
                          ),
                        ),
                        PremiumLegalRow(
                          onRestore: () => _explainStoreNotReady(context),
                        ),
                      ],
                    ),
                    _StepKind.choice => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppButton(
                          label: 'Hesap oluşturun',
                          onPressed: () => _finish(AppRoutes.signUp),
                        ),
                        const SizedBox(height: AppSpacing.space1),
                        AppButton(
                          label: 'Zaten hesabım var',
                          variant: AppButtonVariant.secondary,
                          onPressed: () => _finish(
                            AppRoutes.signInPathReturningTo(AppRoutes.home),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space1),
                        AppButton(
                          label: 'Hesap açmadan devam edin',
                          variant: AppButtonVariant.text,
                          leadingIcon: AppIcons.guest,
                          onPressed: () => _finish(AppRoutes.home),
                        ),
                      ],
                    ),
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

/// The bottom of the flow's ground, faded out in the page's own colour.
///
/// Used by the paywall, where small print sits over the skyline. A scrim
/// rather than a panel: a solid sheet would put a hard edge across a
/// background whose whole point is that it has none, and would hide the
/// city on the one step that keeps scrolling behind it.
class _GroundScrim extends StatelessWidget {
  const _GroundScrim();

  @override
  Widget build(BuildContext context) {
    final ground = context.colors.background;

    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        // Just over half the screen: the ramp has to start above the price
        // cards, and the cards begin around a third of the way up.
        heightFactor: 0.56,
        // Both factors, so the box below is given a *tight* size. With the
        // width left to the incoming constraints the align above hands it
        // a loose box, and a DecoratedBox with no child takes the smallest
        // size it is allowed — which is zero, and paints nothing at all.
        widthFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                ground.withValues(alpha: 0),
                ground.withValues(alpha: 0.88),
                ground,
              ],
              // Most of the fade is spent in the first half, so the part
              // carrying text is already solid rather than nearly so.
              stops: const [0, 0.46, 0.72],
            ),
          ),
        ),
      ),
    );
  }
}

/// Which slide you are on, and a nudge that there is another one.
///
/// **The nudge had to become visible to be a nudge.** The first version
/// shifted the whole row by six pixels over five seconds and decayed as it
/// went; it was there, and nobody saw it. A chevron that travels away from
/// the dots and fades is the same idea at a size the eye actually catches,
/// and it still never prints the word "swipe" — which is the point, since
/// a label telling you to swipe is an instruction on a screen that should
/// not need one.
///
/// Three passes, then still. §1.9 does not count a loop nobody is watching
/// as free, and a hint that never stops is not a hint.
class _PageDots extends StatefulWidget {
  const _PageDots({required this.page, required this.pageCount});

  final int page;
  final int pageCount;

  @override
  State<_PageDots> createState() => _PageDotsState();
}

class _PageDotsState extends State<_PageDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hint = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3900),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) return;
    unawaited(_hint.forward());
  }

  @override
  void didUpdateWidget(_PageDots old) {
    super.didUpdateWidget(old);
    // Once someone has swiped, they know. Stop.
    if (widget.page != old.page && _hint.isAnimating) _hint.stop();
  }

  @override
  void dispose() {
    _hint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onLast = widget.page == widget.pageCount - 1;

    // **The dots are not chrome on a flat page — they sit on the flow's
    // own ground**, which at that height is the skyline, the road and the
    // dot grid all at once. A hairline-coloured dot on that is invisible
    // in both themes, and it was: the row said which slide you were on to
    // nobody. So the idle dots are drawn in the theme's own ink (white on
    // the dark ground) at a fixed alpha rather than in a hairline colour,
    // the current one takes the strongest value each theme has, and both
    // carry a halo in the *ground's* colour so a white dot never lands on
    // a white skyline edge and disappear into it.
    final ink = dark ? AppColors.lightSurface : colors.textPrimary;
    final current = dark ? AppColors.lightSurface : colors.brand;
    final idle = ink.withValues(alpha: dark ? 0.45 : 0.30);
    final halo = (dark ? AppColors.darkVoid : AppColors.lightSurface)
        .withValues(alpha: 0.55);

    return Semantics(
      label: '${widget.pageCount} slayttan ${widget.page + 1}.',
      hint: 'İlerlemek için yana kaydırın',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < widget.pageCount; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.half + 2),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              // The current dot stretches instead of growing: a row of
              // circles where one is fatter reads as a rendering glitch,
              // where one is longer reads as position.
              width: i == widget.page ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i == widget.page ? current : idle,
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(color: halo, blurRadius: 6, spreadRadius: 0.5),
                ],
              ),
            ),
          ],
          // Reserved whether or not it is showing, so the dots do not
          // shuffle sideways when it stops.
          SizedBox(
            width: 26,
            height: 16,
            child: onLast
                ? null
                : AnimatedBuilder(
                    animation: _hint,
                    builder: (context, _) {
                      final pass = (_hint.value * 3) % 1.0;
                      final travel = Curves.easeOut.transform(pass);
                      return Opacity(
                        // Fades out over the three passes as well as
                        // within each one, so it retires rather than
                        // stopping mid-gesture.
                        opacity:
                            (1 - _hint.value) *
                            math.sin(pass * math.pi).clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(travel * 9, 0),
                          child: Icon(
                            AppIcons.forward,
                            size: 15,
                            color: ink.withValues(alpha: 0.7),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Title, one sentence, and the city.
class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.slide,
    required this.story,
    required this.active,
  });

  final OnboardingSlide slide;
  final CityStory story;
  final bool active;

  @override
  Widget build(BuildContext context) {
    // Clipped to this page's own box. SlideArtwork deliberately bleeds its
    // drawing out to the screen edge (see _Bleed), and that edge is
    // supposed to be *this page's* edge — but a PageView does not clip one
    // page's paint from its neighbour's, only the viewport as a whole. Mid
    // swipe, with this page's box no longer flush with the screen, the
    // same bled content could paint past its own boundary and into the
    // page arriving beside it. This ClipRect is that boundary, drawn
    // explicitly rather than assumed.
    return ClipRect(
      child: _StepBody(
        title: slide.title,
        body: slide.body,
        children: [
          // Expanded, not a fixed height: the city is what absorbs the
          // difference between a short phone and a tall one, so no screen
          // ends in a band of empty page.
          Expanded(
            // **One drawing per slide, and no two built the same way** — a
            // map plane, a line schematic, a download ring. Two earlier
            // versions shared one shape across all three (first a
            // photograph of a plan, then a stack of the app's own cards)
            // and both made the three slides read as one screen whose
            // contents changed. See SlideArtwork.
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space2),
              child: SlideArtwork(story: story, active: active),
            ),
          ),
        ],
      ),
    );
  }
}

/// Light / dark / system, offered as three miniatures of the real product
/// rather than three labelled radio buttons.
///
/// Tapping applies the theme immediately instead of on "Devam et": the
/// point of previewing a theme is seeing it, and the screen behind the
/// cards is the largest sample available. It persists on tap too, so
/// leaving onboarding early does not discard the choice.
class _ThemePage extends ConsumerWidget {
  const _ThemePage({required this.picked, required this.onPick});

  /// Null until this page is answered. **Nothing is preselected**: the app
  /// launches on the system setting because that is the best guess before
  /// anyone has said anything, but showing that guess as a chosen answer
  /// means most people move on without ever looking at the other two. An
  /// unanswered question should look unanswered.
  final ThemeMode? picked;

  final ValueChanged<ThemeMode> onPick;

  static const _options = <(ThemeMode, String)>[
    (ThemeMode.light, 'Açık'),
    (ThemeMode.dark, 'Koyu'),
    (ThemeMode.system, 'Sistem'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(themeModeControllerProvider.notifier);

    return _StepBody(
      title: 'Nasıl görünsün?',
      body: 'İstediğiniz zaman ayarlardan değiştirebilirsiniz.',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (option, label) in _options) ...[
              if (option != _options.first.$1)
                const SizedBox(width: AppSpacing.space1),
              Expanded(
                child: ThemePreviewCard(
                  mode: option,
                  label: label,
                  selected: picked == option,
                  onTap: () {
                    // Applied immediately rather than on Continue: the
                    // point of previewing a theme is seeing it, and the
                    // screen behind these cards is the largest sample
                    // available.
                    // Persisting is fire-and-forget: the theme is already
                    // applied in memory, and a write to preferences that
                    // fails must not stop someone leaving this page.
                    unawaited(controller.setThemeMode(option));
                    onPick(option);
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Permission priming: says what the permission buys before the OS dialog
/// appears, and lists the specific things it is used for.
class _PermissionPage extends StatelessWidget {
  const _PermissionPage({
    required this.icon,
    required this.title,
    required this.body,
    required this.reasons,
    required this.allowLabel,
    required this.preview,
    required this.onAllow,
  });

  final IconData icon;
  final String title;
  final String body;
  final List<String> reasons;
  final String allowLabel;

  /// What the permission buys, drawn. Fills the space the heading and the
  /// bottom controls used to leave empty between them.
  final Widget preview;

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return _StepBody(
      title: title,
      body: body,
      // Centred (the default): with the preview in place the payload is
      // tall enough to hold the middle of the page, and pinning it to the
      // bottom would leave the whole gap in one lump under the heading
      // instead of splitting it.
      children: [
        // **Show it or list it, never both.** The reasons card and the
        // preview make the same argument — here is what we would send
        // you — and running them together says it twice and pushes the
        // allow/skip pair off a 390x844 screen. So the tall layout shows
        // the thing, and the short layout falls back to naming it.
        if (MediaQuery.sizeOf(context).height >= 720)
          preview
        else
          GlassSurface(
            borderRadius: AppRadii.card,
            padding: const EdgeInsets.all(AppSpacing.space2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final reason in reasons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.space1),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          AppIcons.fieldValid,
                          size: 16,
                          color: colors.brand,
                        ),
                        const SizedBox(width: AppSpacing.space1),
                        Expanded(
                          child: Text(
                            reason,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.space3),
        // **One button, and it is not a commitment.** There used to be a
        // "Şimdi değil" under it, which is a second way of saying no to a
        // question that already has one: the OS dialog this opens has
        // Allow and Deny on it. Offering the refusal twice made the page
        // read as though the app were pressing, and it let someone skip
        // past the permission without ever seeing what they were
        // refusing. Denial here is not a dead end — the flow moves on
        // either way (see _requestPermission).
        AppButton(label: allowLabel, leadingIcon: icon, onPressed: onAllow),
      ],
    );
  }
}

/// The paywall, at the one point in the flow where it is a fair question.
class _PremiumPage extends StatelessWidget {
  const _PremiumPage();

  @override
  Widget build(BuildContext context) {
    // Not _StepBody. Every other page in the flow is a heading with one
    // sentence and a short payload, and this one is a paywall: it has to
    // carry a crest, a comparison, two prices and the terms, in the order
    // someone deciding whether to pay reads them. Forcing it into the
    // shared shape is what produced an earlier version — a display title
    // with six lines drifting in the middle of an empty screen.
    //
    // **Scaled to the space, not scrolled past it.** The crest and the
    // eleven-row comparison used to sit in a CustomScrollView, and on a
    // normal phone that space is shorter than the two together — the
    // table's last rows sat under the fold, unreachable without scrolling
    // a paywall whose price and button were already fixed below it. A
    // scrollbar on a table that is supposed to be read whole, on the one
    // screen where the price must never be the thing that got cut, is
    // exactly what §1.6 calls unfinished. FittedBox measures this block
    // at its natural size and only shrinks it — never grows it past that
    // size — by whatever the current device's leftover height actually
    // is, so the same code lands unscaled on a tall phone and slightly
    // smaller on a short one, instead of one fixed size guessed for
    // "iPhone" and wrong everywhere else.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space3,
        AppSpacing.space1,
        AppSpacing.space3,
        AppSpacing.space2,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth < 460
              ? constraints.maxWidth
              : 460.0;
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  PremiumCrest(),
                  SizedBox(height: AppSpacing.space2),
                  PremiumComparison(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The last step: the logo, and what an account is for. Its three buttons
/// are not here — they live in the flow's shared bottom slot alongside
/// every other step's primary control.
class _ChoicePage extends StatelessWidget {
  const _ChoicePage();

  @override
  Widget build(BuildContext context) {
    return const _StepBody(
      // **Spread, not stacked at the bottom.** End-aligning this page's
      // payload collected every spare pixel into one band under the
      // heading — on a tall phone, six hundred of them, which is the void
      // §1.2 calls out. Spreading gives the mark the middle of the page
      // and leaves air on both sides of the list instead of all of it in
      // one place.
      payloadAlignment: MainAxisAlignment.spaceEvenly,
      title: 'Hazırsınız',
      // Names the two ways out in the order the buttons offer them, so
      // the page and its controls say the same thing. "Başlayalım" was
      // the last slide's word; repeating it here made the flow feel like
      // it had looped back rather than arrived.
      body:
          'Hesabınızla her cihazda aynı yerden devam edin ya da '
          'doğrudan keşfe başlayın.',
      children: [_BrandSignature(), _AccountBenefits()],
    );
  }
}

/// Three things an account does, each named rather than described.
///
/// Deliberately not a feature list of the app — those are the three intro
/// slides. These are only the things that *stop working* without an
/// account, which is the one question this screen exists to answer.
///
/// One line each, no explanatory second line. The first draft had both,
/// and on a 390×844 phone the page stopped fitting: the primary button
/// went below the fold, which on the screen whose entire job is to get
/// that button pressed is a worse failure than under-explaining.
///
/// **On its own glass panel, not loose on the ground.** Three plain rows
/// with a bare icon and a hairline between them read as an afterthought —
/// especially next to the brand signature above, which is the one thing
/// on the page with any weight. A single panel gives the list an edge and
/// a shadow of its own, and each icon sits in a tinted chip rather than
/// floating unbacked, so the row reads as a fact about the product rather
/// than a caption under it. Not a second gradient (§10 allows one per
/// screen, and the primary button below already spends it) — a flat tint
/// of the brand colour does the same job of marking "this belongs to the
/// app" without spending it twice.
class _AccountBenefits extends StatelessWidget {
  const _AccountBenefits();

  static const _items = <(IconData, String)>[
    (AppIcons.fieldValid, 'Yorumlarınız ve puanlarınız kalır'),
    (AppIcons.exploreCity, 'Favori listeleriniz sizinle taşınır'),
    (AppIcons.notification, 'Randevularınızı takip edersiniz'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = context.reducedMotion;

    return GlassSurface(
      borderRadius: AppRadii.cardLarge,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space2,
        vertical: AppSpacing.space1 + 6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, (icon, title)) in _items.indexed) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.half + 2,
                ),
                child: Container(height: 1, color: colors.hairline),
              ),
            Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.brand.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadii.small),
                      ),
                      child: Icon(icon, size: 17, color: colors.brand),
                    ),
                    const SizedBox(width: AppSpacing.space1 + 4),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTextStyles.body.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                )
                // One after another rather than together, so the list
                // reads as being told rather than dumped on screen at
                // once — the same reasoning the slides' own lists follow
                // (§1.5).
                .animate(delay: Duration(milliseconds: 110 * index))
                .fadeIn(duration: reduced ? Duration.zero : 360.ms)
                .slideX(
                  begin: reduced ? 0 : 0.06,
                  duration: reduced ? Duration.zero : 360.ms,
                  curve: Curves.easeOutCubic,
                ),
          ],
        ],
      ),
    );
  }
}

/// The mark alone, holding the middle of the page.
///
/// **The full lockup used to sit above the title and it was in the way.**
/// A wordmark over a display heading is two names for the same thing in
/// the same corner, and it pushed the one sentence this page has down into
/// the middle of the screen. The mark now *is* what occupies the middle,
/// which is both a better place for it and the answer to the empty band
/// that sat there.
///
/// No wordmark: the heading is doing the talking, and the mark is
/// recognisable on its own.
///
/// **Sitting on its own light, not floating in bare ground.** A flat mark
/// dropped in the middle of an otherwise empty page is the "her şey
/// ortalanmış" arrangement §1.2 rules out — it reads as a placeholder
/// rather than as the page's one deliberate object. A soft halo of the
/// brand colour behind it and a glass ring around it give it a place to
/// sit rather than a coordinate to float at. The halo is a plain radial
/// fade of one colour, not the signature three-stop gradient (§10 spends
/// that once per screen, and the primary button below already does), so
/// it reads as light rather than as a second brand mark.
///
/// Which file depends on the ground (§10). The pin in the full-colour mark
/// is negative space, so on the dark theme's ground the hole fills in and
/// the pin vanishes; there the silhouette is used and painted in the
/// page's own text colour, which brings the hole back.
class _BrandSignature extends StatelessWidget {
  const _BrandSignature();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = context.reducedMotion;

    final mark = dark
        ? ColorFiltered(
            colorFilter: ColorFilter.mode(colors.textPrimary, BlendMode.srcIn),
            child: const Image(
              image: AssetImage('assets/brand/mark_mono.png'),
              height: 60,
              semanticLabel: 'CityMate',
            ),
          )
        : const Image(
            image: AssetImage('assets/brand/mark.png'),
            height: 60,
            semanticLabel: 'CityMate',
          );

    return Center(
          child: Container(
            width: 172,
            height: 172,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  colors.brand.withValues(alpha: dark ? 0.24 : 0.14),
                  colors.brand.withValues(alpha: 0),
                ],
              ),
            ),
            child: Container(
              width: 124,
              height: 124,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.surface.withValues(alpha: dark ? 0.55 : 0.75),
                border: Border.all(color: colors.hairline),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gradientBottom.withValues(alpha: 0.18),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: mark,
            ),
          ),
        )
        .animate()
        .fadeIn(duration: reduced ? Duration.zero : 460.ms)
        .scale(
          begin: Offset(reduced ? 1 : 0.82, reduced ? 1 : 0.82),
          end: const Offset(1, 1),
          duration: reduced ? Duration.zero : 560.ms,
          curve: Curves.easeOutBack,
        );
  }
}

/// The shared shape of every page: oversized title, one supporting
/// sentence, then whatever that page carries.
class _StepBody extends StatelessWidget {
  const _StepBody({
    required this.title,
    required this.body,
    required this.children,
    this.payloadAlignment = MainAxisAlignment.center,
  });

  final String title;
  final String body;

  /// The page's payload, centred in whatever space is left over. Primary
  /// controls never go here — they live in the flow's shared bottom slot.
  final List<Widget> children;

  /// Where the payload sits in the space the heading leaves behind.
  ///
  /// Centring is right when the payload fills that space — the map pages,
  /// where the hero takes everything. It is wrong when the payload is a
  /// short fixed block: on a tall phone it produced a gap above *and*
  /// below, and a composition floating between two voids is what an
  /// unfinished page looks like (§1.2). Those pages align to the end
  /// instead, so their content stacks onto the button they lead to and
  /// the slack collects in one place, under the heading, where it reads
  /// as breathing room.
  final MainAxisAlignment payloadAlignment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // The heading is anchored near the top and the payload takes the
    // space that is left, centred inside it.
    //
    // Centring the whole column instead — the previous arrangement — put
    // the title in the vertical middle of a tall phone with roughly 600px
    // of empty screen above it and 400 below the tiles. Nothing was
    // wrong with any single element; the page just read as unfinished,
    // because a composition that floats in the middle of a large void is
    // what an unfinished page looks like. Pinning the heading gives the
    // page a top edge and hands the slack to the content.
    //
    // Still a SliverFillRemaining: at a large text scale the content
    // exceeds the viewport and this scrolls rather than overflowing.
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space3,
              AppSpacing.space2,
              AppSpacing.space3,
              AppSpacing.space2,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.display.copyWith(
                        color: colors.textPrimary,
                        fontSize: 34,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space1),
                    Text(
                      body,
                      style: AppTextStyles.body.copyWith(
                        color: colors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.space2,
                        ),
                        child: Column(
                          mainAxisAlignment: payloadAlignment,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

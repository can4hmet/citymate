import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/mesh_field.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/onboarding/application/onboarding_controller.dart';
import 'package:citymate/features/onboarding/domain/onboarding_slide.dart';
import 'package:citymate/features/onboarding/presentation/widgets/city_canvas.dart';
import 'package:citymate/features/onboarding/presentation/widgets/continuous_ribbon.dart';
import 'package:citymate/features/onboarding/presentation/widgets/map_overlay_bar.dart';
import 'package:citymate/features/onboarding/presentation/widgets/permission_preview.dart';
import 'package:citymate/features/onboarding/presentation/widgets/premium_offer.dart';
import 'package:citymate/features/onboarding/presentation/widgets/theme_preview_card.dart';
import 'package:citymate/features/onboarding/presentation/widgets/transit_diagram.dart';
import 'package:flutter/material.dart';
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
/// What each intro slide carries now is one [CityCanvas] — the same city,
/// drawing itself, doing whatever that slide is about. It is the hero, it
/// takes all the space that is left, and it is the reason none of these
/// pages ends in a block of empty screen.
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
  ];

  /// Runs while the last slide settles, before its button appears.
  Timer? _startDelay;

  /// Runs between choosing a theme and moving on from that step.
  Timer? _themeAdvance;

  /// Null until the theme step is answered. That step starts with nothing
  /// selected on purpose (see [_ThemePage]), so the flow has to know
  /// whether an answer exists before it will let anyone past it.
  ThemeMode? _pickedTheme;

  bool _startVisible = false;

  @override
  void dispose() {
    _themeAdvance?.cancel();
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
  /// Takes the theme choice and then leaves on its own.
  ///
  /// **No Continue button on that step.** Choosing is the whole
  /// interaction, and the answer is visible the instant it is made — the
  /// entire screen changes colour. Asking someone to then confirm the
  /// thing they can already see is a button that exists to be pressed
  /// rather than to do anything. The pause before moving on is there so
  /// the change can be looked at, and so a wrong tap can be corrected:
  /// picking again restarts it.
  void _pickTheme(ThemeMode mode) {
    _themeAdvance?.cancel();
    setState(() => _pickedTheme = mode);
    _themeAdvance = Timer(const Duration(seconds: 2), () {
      if (mounted && _steps[_page] == _StepKind.theme) unawaited(_next());
    });
  }

  void _onPageSettled(int page) {
    _themeAdvance?.cancel();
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
    await ref.read(onboardingControllerProvider.notifier).markCompleted();
    if (!mounted) return;
    context.go(destination);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MeshField(),
          // One band running behind every page, sliding slower than they
          // do. It is what makes the flow read as one surface you travel
          // along rather than a stack of separate screens.
          ContinuousRibbon(page: _offset, pageCount: _steps.length),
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
                    // The theme step moves on by itself once it has been
                    // answered; the reserved height keeps the page from
                    // jumping as the steps around it swap their controls.
                    _StepKind.theme => const SizedBox(height: 52),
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
    final onLast = widget.page == widget.pageCount - 1;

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
                color: i == widget.page ? colors.brand : colors.hairline,
                borderRadius: BorderRadius.circular(4),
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
                            color: colors.textTertiary,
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
    return _StepBody(
      title: slide.title,
      body: slide.body,
      children: [
        // Expanded, not a fixed height: the city is what absorbs the
        // difference between a short phone and a tall one, so no screen
        // ends in a band of empty page.
        Expanded(
          // Full-bleed, escaping the page's own side padding. The city is
          // meant to run off both edges of the screen, and inside the
          // padding it stopped 24px short of each one, which put a hard
          // vertical line down both sides of a drawing whose whole point
          // is that it has no edges.
          // **The transit slide is not a map.** Every network in the
          // world publishes itself as a schematic rather than as a map,
          // because a schematic answers the only question a rider has:
          // which line, how many stops, where to change. Drawing it that
          // way also breaks the run of three identical crops of the same
          // city plan, which is what made the flow read as one screen
          // with its contents swapped rather than as three things worth
          // looking at.
          child: story == CityStory.transit
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space2),
                  child: TransitDiagram(active: active),
                )
              : _FullBleed(
                  child: CityCanvas(
                    story: story,
                    active: active,
                    overlay: switch (story) {
                      CityStory.discover => null,
                      CityStory.transit => null,
                      CityStory.offline => const MapOverlayBar.offlineStatus(),
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

/// Lets a child ignore the horizontal padding its ancestors imposed and
/// span the full window instead.
///
/// [OverflowBox] rather than a negative margin, which Flutter has no such
/// thing as: it hands the child looser constraints than it was given and
/// centres it, so the child gets the real window width while the layout
/// around it keeps its own.
class _FullBleed extends StatelessWidget {
  const _FullBleed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return OverflowBox(
      maxWidth: width,
      child: SizedBox(width: width, child: child),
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
    // shared shape is what produced the previous version — a display
    // title with six lines drifting in the middle of an empty screen.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          // The bottom pad is what keeps the last plan card from sitting
          // under the pinned button when the page does scroll.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space3,
            AppSpacing.space1,
            AppSpacing.space3,
            AppSpacing.space2,
          ),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PremiumCrest(),
                    SizedBox(height: AppSpacing.space2),
                    PremiumComparison(),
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

/// The last step: the logo, and what an account is for. Its three buttons
/// are not here — they live in the flow's shared bottom slot alongside
/// every other step's primary control.
class _ChoicePage extends StatelessWidget {
  const _ChoicePage();

  @override
  Widget build(BuildContext context) {
    return const _StepBody(
      payloadAlignment: MainAxisAlignment.end,
      // The only page in the flow that carries the logo. This is where
      // someone decides whether to hand over an email address, so it is
      // the one moment worth saying whose app this is — and the mark is
      // legible here because the page ground is light, which is the
      // condition it needs (see SplashScreen).
      leading: _BrandLockup(),
      title: 'Hazırsınız',
      // Names the two ways out in the order the buttons offer them, so
      // the page and its controls say the same thing. "Başlayalım" was
      // the last slide's word; repeating it here made the flow feel like
      // it had looped back rather than arrived.
      body:
          'Hesabınızla her cihazda aynı yerden devam edin ya da '
          'doğrudan keşfe başlayın.',
      children: [_AccountBenefits()],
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
class _AccountBenefits extends StatelessWidget {
  const _AccountBenefits();

  static const _items = <(IconData, String)>[
    (AppIcons.fieldValid, 'Yorumlarınız ve puanlarınız kalır'),
    (AppIcons.exploreCity, 'Favori listeleriniz sizinle taşınır'),
    (AppIcons.notification, 'Randevularınızı takip edersiniz'),
  ];

  /// A hairline between rows rather than a tile behind each icon.
  ///
  /// Three tinted squares stacked down the page read as three buttons
  /// waiting to be pressed, on the one screen where the actual buttons
  /// are directly underneath them. Rules make the same three lines read
  /// as what they are: a short list of what an account keeps.

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, (icon, title)) in _items.indexed) ...[
          if (index > 0)
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
              color: colors.hairline,
            ),
          Row(
            children: [
              Icon(icon, size: 18, color: colors.brand),
              const SizedBox(width: AppSpacing.space2 - 2),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.body.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The logo as drawn, sized to introduce the page rather than dominate it.
class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.space1),
      child: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          // Larger than it was: this is the one screen that introduces
          // the product by name, and at 96 the lockup read as a footnote
          // above the heading rather than as the thing signing it.
          width: 132,
          child: Image(
            image: AssetImage('assets/brand/logo_full.png'),
            semanticLabel: 'CityMate, Şehir Rehberi',
          ),
        ),
      ),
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
    this.leading,
    this.payloadAlignment = MainAxisAlignment.center,
  });

  final String title;
  final String body;

  /// The page's payload, centred in whatever space is left over. Primary
  /// controls never go here — they live in the flow's shared bottom slot.
  final List<Widget> children;

  /// Optional block above the heading. Only the final page uses one.
  final Widget? leading;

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
                    if (leading != null)
                      Align(alignment: Alignment.centerLeft, child: leading),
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

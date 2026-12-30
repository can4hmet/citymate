import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/onboarding/presentation/widgets/slide_autoplay.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Which of the four things the product does a slide is about.
///
/// It lives here rather than in a shared enum file because the artwork is
/// now the only thing that varies by story — the abandoned `CityCanvas`
/// that used to switch on it (one map photograph, three overlays) is gone,
/// and with it the reason for the enum to be somewhere neutral.
enum CityStory {
  /// Streets, blocks, and the businesses standing on them.
  discover,

  /// The transit network: three routes and their stations.
  transit,

  /// The city being stored on the device.
  offline,

  /// A question, and the answer coming back out of the app's own data.
  assistant,
}

/// The hero of an intro slide: one full-bleed drawing per slide, and **no
/// two of them are the same drawing.**
///
/// Three earlier versions are worth recording, because each failed for its
/// own reason.
///
/// 1. One photograph of one map plan on all three slides with a different
///    layer on top. The flow read as a single screen whose contents
///    changed, and it showed a picture rather than the product.
/// 2. A collage of the app's own cards — the business row, the filter
///    chips, the download tile — loosely stacked. Honest about the
///    product, but three slides sharing one rounded card with one rim and
///    one shadow is still one visual language repeated three times.
/// 3. Three different geometries, but two of them made of text: a station
///    list and a ring over a checklist next to a full-bleed map. Distinct,
///    and plainly thinner than the slide beside them.
///
/// What is here now: each slide is a drawing that fills the space, and
/// each is about a different thing the product does, so each is drawn from
/// different material.
///
/// * **Places.** Slide one is the map: streets, blocks, and the category
///   pins standing on them. Every pin can be tapped and names itself —
///   the introduction is the product, not a picture of it.
/// * **Lines.** Slide two is the network: no blocks, no pins, three routes
///   crossing the city with their stations on them. Tap a line's badge and
///   the line comes forward. A transit map does not look like a street map
///   and this one does not either.
/// * **Storage.** Slide three is the city being put in your pocket: the
///   plan colours in from left to right behind a ring that fills once, and
///   stops, downloaded.
class SlideArtwork extends StatelessWidget {
  const SlideArtwork({required this.story, required this.active, super.key});

  final CityStory story;

  /// A PageView builds every child up front; without this the drawing
  /// would arrive two screens away and be over before it is looked at.
  final bool active;

  /// The box all three are laid out inside.
  ///
  /// The drawings do not stretch — a composition is not a list — so on a
  /// tall phone the leftover height collected under the artwork as one
  /// band of empty ground. Centring splits it above and below.
  ///
  /// **Centring only works because the road moved.** The first attempt
  /// dropped the artwork straight onto the route the background draws
  /// across the flow, and that route is the one thing tying the slides
  /// together. It now runs low enough to pass underneath (see
  /// `OnboardingField`). On a short phone this box is clamped by the
  /// parent and nothing changes.
  static const _height = 372.0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        height: _height,
        width: double.infinity,
        child: switch (story) {
          CityStory.discover => _PlacesMap(active: active),
          CityStory.transit => _NetworkMap(active: active),
          CityStory.offline => _StoredCity(active: active),
          CityStory.assistant => _AssistantAnswer(active: active),
        },
      ),
    );
  }
}

/// One business on the introduction's map.
typedef _Place = ({
  IconData glyph,
  Color Function(AppCategoryColors) colour,
  double x,
  double y,
  String name,
  String detail,
});

/// Full-bleed: the drawing runs off both edges of the screen and fades out
/// top and bottom, so it sits *in* the ground rather than on it.
///
/// The fade has to be generous. A short ramp left the ends of streets
/// standing on their own above and below it — stubs of line with nothing
/// attached, which is what a drawing looks like when it has been cropped
/// rather than when it continues.
class _Bleed extends StatelessWidget {
  const _Bleed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    return Positioned.fill(
      child: IgnorePointer(
        child: OverflowBox(
          maxWidth: width,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x00000000),
                Color(0xFF000000),
                Color(0xFF000000),
                Color(0x00000000),
              ],
              stops: [0, 0.24, 0.74, 1],
            ).createShader(rect),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The label a selected place carries: pill-shaped, opaque, small.
class _Callout extends StatelessWidget {
  const _Callout({
    required this.colour,
    required this.icon,
    required this.title,
    required this.detail,
  });

  final Color colour;
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space1,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: colors.hairline),
        boxShadow: [
          BoxShadow(
            color: AppColors.gradientBottom.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colour.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: colour),
          ),
          const SizedBox(width: AppSpacing.space1),
          // Flexible, and both lines clipped: a route name like
          // "Zincirlikuyu — Söğütlüçeşme" is wider than a 320px phone, and
          // an unbounded Row inside a Positioned does not wrap, it
          // overflows.
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall
                      .weighted(FontWeight.w800)
                      .copyWith(color: colors.textPrimary),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textSecondary,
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

/// Puts a floating thing under (or over) a point on the drawing without
/// letting it run off the side.
///
/// The label of a pin near the left edge hangs to the right of it, the
/// label of a pin near the right edge hangs to the left, and everything in
/// between is centred under its pin. A fixed offset would push half of
/// them off the screen.
class _Anchored extends StatelessWidget {
  const _Anchored({required this.x, required this.top, required this.child});

  final double x;
  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: Row(
        mainAxisAlignment: x < 0.35
            ? MainAxisAlignment.start
            : x > 0.65
            ? MainAxisAlignment.end
            : MainAxisAlignment.center,
        children: [Flexible(child: child)],
      ),
    );
  }
}

// ── Slide 1 — places ─────────────────────────────────────────────────────

/// The map, with the businesses on it, and every one of them tappable.
///
/// **Tappable is the point.** §1.6 rules out a control that does nothing;
/// an onboarding slide is not a control, but a screen full of pins that
/// ignore a finger teaches the wrong thing about the product on the first
/// screen of it. Tapping a pin here does exactly what tapping a pin does
/// inside the app: it names the place.
class _PlacesMap extends StatefulWidget {
  const _PlacesMap({required this.active});

  final bool active;

  @override
  State<_PlacesMap> createState() => _PlacesMapState();
}

class _PlacesMapState extends State<_PlacesMap> {
  static const _places = <_Place>[
    (
      glyph: AppIcons.categoryCafe,
      colour: _cafe,
      x: 0.44,
      y: 0.44,
      name: 'Kahve Durağı',
      detail: '4,6 · 320 m · şu an açık',
    ),
    (
      glyph: AppIcons.categoryBarber,
      colour: _barber,
      x: 0.17,
      y: 0.28,
      name: 'Berber Adem',
      detail: '4,8 · randevu alınabilir',
    ),
    (
      glyph: AppIcons.categoryMarket,
      colour: _market,
      x: 0.79,
      y: 0.21,
      name: 'Günaydın Market',
      detail: '4,3 · 24 saat açık',
    ),
    (
      glyph: AppIcons.categoryPharmacy,
      colour: _pharmacy,
      x: 0.70,
      y: 0.63,
      name: 'Merkez Eczanesi',
      detail: 'bu gece nöbetçi',
    ),
    (
      glyph: AppIcons.categoryRestaurant,
      colour: _restaurant,
      x: 0.15,
      y: 0.66,
      name: 'Liman Lokantası',
      detail: '4,5 · menü var',
    ),
    (
      glyph: AppIcons.categoryHospital,
      colour: _hospital,
      x: 0.87,
      y: 0.86,
      name: 'Şehir Hastanesi',
      detail: 'acil · 24 saat',
    ),
  ];

  // Records cannot hold a field reference, so each place names its colour
  // with a function off the palette. Cheaper than passing six colours
  // through every layer, and it keeps the list const.
  static Color _cafe(AppCategoryColors c) => c.cafe;
  static Color _barber(AppCategoryColors c) => c.barber;
  static Color _market(AppCategoryColors c) => c.market;
  static Color _pharmacy(AppCategoryColors c) => c.pharmacy;
  static Color _restaurant(AppCategoryColors c) => c.restaurant;
  static Color _hospital(AppCategoryColors c) => c.hospital;

  int _selected = 0;

  /// Walks the pins once on arrival — see [SlideAutoplay] — so the slide
  /// demonstrates that it is tappable instead of waiting to be found.
  late final _autoplay = SlideAutoplay(
    itemCount: _places.length,
    onStep: (index) => setState(() => _selected = index),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.active) _autoplay.start(reducedMotion: context.reducedMotion);
  }

  @override
  void didUpdateWidget(_PlacesMap old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _autoplay.start(reducedMotion: context.reducedMotion);
    } else if (!widget.active && old.active) {
      _autoplay.stop();
    }
  }

  @override
  void dispose() {
    _autoplay.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (_selected == index) return;
    _autoplay.stop();
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final categories = dark
        ? const AppCategoryColors.dark()
        : const AppCategoryColors.light();
    final selected = _places[_selected];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            _Bleed(
              child: CustomPaint(
                painter: _CityPlan(
                  // The street colour has to carry on a pale ground as
                  // well as a dark one; the hairline that reads on dark
                  // all but vanished on light.
                  street: dark ? colors.hairline : colors.border,
                  // The blocks carry the "seen from above" reading, so
                  // they have to be visible as shapes rather than as a
                  // suggestion. On light they take the hairline tone,
                  // which is a step darker than the muted fill and the
                  // difference between a city and a faint stain.
                  block: dark ? colors.surfaceMuted : colors.hairline,
                  blockAlpha: dark ? 0.85 : 0.95,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            for (final (index, place) in _places.indexed)
              Positioned(
                left: place.x * w - 22,
                top: place.y * h - 26,
                child: GestureDetector(
                  onTap: () => _select(index),
                  behavior: HitTestBehavior.opaque,
                  child: Semantics(
                    button: true,
                    selected: index == _selected,
                    label: '${place.name}, ${place.detail}',
                    child: SizedBox(
                      // The 44px floor, kept even though the drawn pin is
                      // smaller than that.
                      width: 44,
                      height: 52,
                      child: Center(
                        child: _PinMark(
                          glyph: place.glyph,
                          colour: place.colour(categories),
                          rim: colors.surface,
                          radius: index == _selected ? 17 : 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            _Anchored(
              x: selected.x,
              top: selected.y * h + 30,
              child: _Callout(
                colour: selected.colour(categories),
                icon: selected.glyph,
                title: selected.name,
                detail: selected.detail,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A pin, as a widget rather than as paint, because this one has to be
/// tappable and has to grow when it is chosen.
class _PinMark extends StatelessWidget {
  const _PinMark({
    required this.glyph,
    required this.colour,
    required this.rim,
    required this.radius,
  });

  final IconData glyph;
  final Color colour;
  final Color rim;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      width: radius * 2.2,
      height: radius * 3.2,
      child: CustomPaint(
        painter: _PinPainter(glyph: glyph, colour: colour, rim: rim),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter({
    required this.glyph,
    required this.colour,
    required this.rim,
  });

  final IconData glyph;
  final Color colour;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2.2;
    final centre = Offset(size.width / 2, r + 1);
    final path = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
      Path()
        ..moveTo(centre.dx - r * 0.62, centre.dy + r * 0.6)
        ..lineTo(centre.dx, centre.dy + r * 2.1)
        ..lineTo(centre.dx + r * 0.62, centre.dy + r * 0.6)
        ..close(),
    );

    canvas
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.gradientBottom.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawPath(path, Paint()..color = colour)
      ..drawPath(
        path,
        Paint()
          ..color = rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.22,
      );

    final glyphPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(glyph.codePoint),
        style: TextStyle(
          fontSize: r * 1.05,
          fontFamily: glyph.fontFamily,
          package: glyph.fontPackage,
          color: rim,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    glyphPainter.paint(
      canvas,
      centre - Offset(glyphPainter.width / 2, glyphPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_PinPainter old) =>
      old.colour != colour || old.rim != rim || old.glyph != glyph;
}

/// Streets and blocks: the city seen from above.
///
/// Blocks as well as streets, because a plan made only of lines reads as a
/// diagram; the filled blocks are what make it read as a city.
///
/// **Every street ends inside the fade.** They used to run past it, which
/// left short stubs of line hanging above and below the drawing where the
/// mask had already gone to nothing.
class _CityPlan extends CustomPainter {
  const _CityPlan({
    required this.street,
    required this.block,
    required this.blockAlpha,
    this.reveal = 1,
    this.muted,
  });

  final Color street;
  final Color block;
  final double blockAlpha;

  /// How much of the plan, left to right, is drawn in full colour. Used by
  /// the download slide; everywhere else it is 1.
  final double reveal;

  /// What the not-yet-revealed part is drawn in. Null when [reveal] is 1.
  final Color? muted;

  static const _blocks = <Rect>[
    Rect.fromLTWH(0.02, 0.16, 0.24, 0.16),
    Rect.fromLTWH(0.30, 0.14, 0.30, 0.18),
    Rect.fromLTWH(0.66, 0.16, 0.28, 0.14),
    Rect.fromLTWH(0.04, 0.38, 0.20, 0.22),
    Rect.fromLTWH(0.28, 0.38, 0.26, 0.14),
    Rect.fromLTWH(0.60, 0.38, 0.16, 0.20),
    Rect.fromLTWH(0.80, 0.36, 0.18, 0.24),
    Rect.fromLTWH(0.08, 0.66, 0.28, 0.18),
    Rect.fromLTWH(0.42, 0.64, 0.22, 0.22),
    Rect.fromLTWH(0.70, 0.66, 0.24, 0.16),
  ];

  /// (from, to, width). Vertical runs stop at 0.08/0.92 so their ends sit
  /// where the mask has already faded them out.
  static const _streets = <(Offset, Offset, double)>[
    (Offset(-0.05, 0.35), Offset(1.05, 0.33), 9),
    (Offset(-0.05, 0.63), Offset(1.05, 0.61), 7),
    (Offset(0.27, 0.08), Offset(0.38, 0.92), 8),
    (Offset(0.64, 0.08), Offset(0.68, 0.92), 5),
    (Offset(-0.05, 0.14), Offset(0.30, 0.10), 3),
    (Offset(0.78, 0.09), Offset(1.05, 0.30), 3),
    (Offset(0.06, 0.88), Offset(1.05, 0.85), 4),
  ];

  void _drawPlan(Canvas canvas, Size size, Color streets, Color blocks) {
    final blockPaint = Paint()..color = blocks;
    for (final rect in _blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            rect.left * size.width,
            rect.top * size.height,
            rect.width * size.width,
            rect.height * size.height,
          ),
          const Radius.circular(6),
        ),
        blockPaint,
      );
    }

    final road = Paint()
      ..color = streets
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (from, to, width) in _streets) {
      road.strokeWidth = width;
      canvas.drawLine(
        Offset(from.dx * size.width, from.dy * size.height),
        Offset(to.dx * size.width, to.dy * size.height),
        road,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final dim = muted;
    if (dim == null || reveal >= 1) {
      _drawPlan(canvas, size, street, block.withValues(alpha: blockAlpha));
      return;
    }

    _drawPlan(canvas, size, dim, dim.withValues(alpha: 0.5));
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width * reveal, size.height));
    _drawPlan(canvas, size, street, block.withValues(alpha: blockAlpha));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CityPlan old) =>
      old.street != street ||
      old.block != block ||
      old.reveal != reveal ||
      old.muted != muted;
}

// ── Slide 2 — lines ──────────────────────────────────────────────────────

/// The transit network: three routes across the city, and the one you
/// picked brought forward.
///
/// No blocks and no pins — a transit map is a different kind of drawing
/// from a street map, and the difference is exactly that it throws away
/// everything that is not a line. The street grid survives as a whisper
/// underneath so the routes have a city to run through.
class _NetworkMap extends StatefulWidget {
  const _NetworkMap({required this.active});

  final bool active;

  @override
  State<_NetworkMap> createState() => _NetworkMapState();
}

typedef _Route = ({
  String code,
  String name,
  String note,
  Color Function(AppTransitColors) colour,
  List<Offset> path,

  /// The stations along [path], one per point. The first and last sit off
  /// the edge of the drawing — the route continues past the screen, which
  /// is what a real line does — so only the ones in between are labelled.
  List<String> stations,

  /// Where the badge sits on the route, as a fraction along it.
  double badgeAt,
});

class _NetworkMapState extends State<_NetworkMap> {
  static const _routes = <_Route>[
    (
      code: 'M4',
      name: 'Kadıköy — Sabiha Gökçen',
      note: 'her 6 dakikada · 06.00–00.30',
      colour: _metro,
      path: [
        Offset(-0.05, 0.74),
        Offset(0.22, 0.60),
        Offset(0.52, 0.58),
        Offset(0.78, 0.42),
        Offset(1.05, 0.34),
      ],
      stations: [
        'Kadıköy',
        'Ayrılık Çeşmesi',
        'Ünalan',
        'Kozyatağı',
        'Sabiha Gökçen',
      ],
      badgeAt: 0.30,
    ),
    (
      code: 'T1',
      name: 'Kabataş — Bağcılar',
      note: 'her 8 dakikada · 06.00–23.30',
      colour: _tram,
      // **Enters and leaves at the sides, never at the top or bottom.**
      // The mask that fades this drawing into the ground runs vertically,
      // so a route that ends above or below it stops in mid-air with a
      // visible cap on it — a line sticking out of the blur. Off the left
      // and right edges there is no mask and the route simply continues
      // past the screen, which is what a real line does.
      path: [
        Offset(-0.05, 0.16),
        Offset(0.24, 0.30),
        Offset(0.38, 0.56),
        Offset(0.60, 0.82),
        Offset(1.05, 0.88),
      ],
      stations: ['Kabataş', 'Eminönü', 'Beyazıt', 'Aksaray', 'Bağcılar'],
      badgeAt: 0.34,
    ),
    (
      code: '34',
      name: 'Zincirlikuyu — Söğütlüçeşme',
      note: 'her 4 dakikada · 24 saat',
      colour: _bus,
      path: [
        Offset(-0.05, 0.18),
        Offset(0.30, 0.14),
        Offset(0.66, 0.24),
        Offset(0.88, 0.52),
        Offset(1.05, 0.78),
      ],
      stations: [
        'Zincirlikuyu',
        'Mecidiyeköy',
        'Altunizade',
        'Acıbadem',
        'Söğütlüçeşme',
      ],
      // Up in the top-left corner, deliberately: at 0.62 this badge sat
      // exactly where the metro's "Kozyatağı" label wants to be, and one
      // of the two always lost.
      badgeAt: 0.18,
    ),
  ];

  static Color _metro(AppTransitColors c) => c.metro;
  static Color _tram(AppTransitColors c) => c.tram;
  static Color _bus(AppTransitColors c) => c.bus;

  int _selected = 0;

  /// Walks the three routes once on arrival — see [SlideAutoplay] and its
  /// twin on [_PlacesMapState] — so the badges demonstrate themselves
  /// before anyone is asked to tap one.
  late final _autoplay = SlideAutoplay(
    itemCount: _routes.length,
    onStep: (index) => setState(() => _selected = index),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.active) _autoplay.start(reducedMotion: context.reducedMotion);
  }

  @override
  void didUpdateWidget(_NetworkMap old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _autoplay.start(reducedMotion: context.reducedMotion);
    } else if (!widget.active && old.active) {
      _autoplay.stop();
    }
  }

  @override
  void dispose() {
    _autoplay.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (_selected == index) return;
    _autoplay.stop();
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selected = index);
  }

  /// Where a fraction along a route falls, in normalised space. Linear
  /// between vertices, which is close enough at this size and avoids
  /// measuring a path just to place a badge.
  Offset _at(List<Offset> path, double f) {
    final scaled = f.clamp(0.0, 0.999) * (path.length - 1);
    final i = scaled.floor();
    return Offset.lerp(path[i], path[i + 1], scaled - i)!;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lines = dark
        ? const AppTransitColors.dark()
        : const AppTransitColors.light();
    final selected = _routes[_selected];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            _Bleed(
              child: CustomPaint(
                painter: _Network(
                  routes: [
                    for (final route in _routes)
                      (route.colour(lines), route.path),
                  ],
                  selected: _selected,
                  ground: dark ? colors.hairline : colors.border,
                  rim: colors.surface,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            // The stations of the line you picked, named. A network map
            // with unlabelled dots on it tells you a route exists and
            // nothing about where it goes — which is the one question this
            // slide's heading asks. Only the chosen line is labelled;
            // fifteen names at once is how a transit map becomes soup.
            for (final (index, name) in selected.stations.indexed)
              if (index > 0 && index < selected.stations.length - 1)
                _StationLabel(
                  name: name,
                  at: selected.path[index],
                  width: w,
                  height: h,
                ),
            // **The chosen line's badge comes off.** Its name is already
            // set in the callout below and its stations are already
            // labelled; leaving the badge on put a coloured chip on top of
            // one of those labels every time. What is left is exactly the
            // two lines you can switch to, which is what a badge is for
            // here.
            for (final (index, route) in _routes.indexed)
              if (index != _selected)
                Builder(
                  builder: (context) {
                    final at = _at(route.path, route.badgeAt);
                    return Positioned(
                      left: at.dx * w - 22,
                      top: at.dy * h - 22,
                      child: GestureDetector(
                        onTap: () => _select(index),
                        behavior: HitTestBehavior.opaque,
                        child: Semantics(
                          button: true,
                          label: '${route.code} hattını gösterin',
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: _LineBadge(
                                code: route.code,
                                colour: route.colour(lines),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            _Anchored(
              x: 0.5,
              top: h - 62,
              child: _Callout(
                colour: selected.colour(lines),
                icon: switch (_selected) {
                  0 => AppIcons.transitMetro,
                  1 => AppIcons.transitTram,
                  _ => AppIcons.transitBus,
                },
                title: selected.name,
                detail: selected.note,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A station's name, sitting directly above its dot.
///
/// **Centred on the dot, close to it, and on its own ground.** Two earlier
/// placements failed: hanging the name off one side by a fixed offset put
/// each label a different distance from its station, which read as three
/// names scattered near a line rather than as three stations; and setting
/// them in bare type with a soft halo left them unreadable wherever a
/// route crossed underneath. A small opaque plate under the name fixes the
/// second, and centring on the dot fixes the first.
class _StationLabel extends StatelessWidget {
  const _StationLabel({
    required this.name,
    required this.at,
    required this.width,
    required this.height,
  });

  final String name;
  final Offset at;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Centred on the dot, except near the edges, where the plate is nudged
    // inward so a long name cannot run off the drawing.
    final shift = at.dx > 0.72
        ? -0.88
        : at.dx < 0.20
        ? -0.12
        : -0.5;

    return Positioned(
      left: at.dx * width,
      // Just above the dot: close enough that the name plainly belongs to
      // it, clear enough that it is not sitting on the route.
      top: at.dy * height - 27,
      child: FractionalTranslation(
        translation: Offset(shift, 0),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width * 0.55),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              // The page colour rather than the surface colour: this is a
              // label lying on the drawing, not a card floating over it,
              // and a white plate on a pale ground would be a card.
              color: colors.background.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(AppRadii.small),
            ),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall
                  .weighted(FontWeight.w800)
                  .copyWith(color: colors.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line's number, the way a network map prints it.
class _LineBadge extends StatelessWidget {
  const _LineBadge({required this.code, required this.colour});

  final String code;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: colour,
        borderRadius: BorderRadius.circular(AppRadii.small),
        border: Border.all(color: context.colors.surface, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.gradientBottom.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Text(
        code,
        style: AppTextStyles.labelSmall.copyWith(color: AppColors.onBrand),
      ),
    );
  }
}

/// The routes, with their stations, over a whisper of a street grid.
class _Network extends CustomPainter {
  const _Network({
    required this.routes,
    required this.selected,
    required this.ground,
    required this.rim,
  });

  final List<(Color, List<Offset>)> routes;
  final int selected;

  /// The street grid under the network, kept faint on purpose: it is there
  /// so the routes are running through a city rather than floating.
  final Color ground;

  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = ground.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 1; i < 5; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    for (var i = 1; i < 6; i++) {
      final x = size.width * i / 6;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }

    for (final (index, (colour, points)) in routes.indexed) {
      final chosen = index == selected;
      final path = Path();
      for (final (i, point) in points.indexed) {
        final at = Offset(point.dx * size.width, point.dy * size.height);
        if (i == 0) {
          path.moveTo(at.dx, at.dy);
        } else {
          path.lineTo(at.dx, at.dy);
        }
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = colour.withValues(alpha: chosen ? 1 : 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = chosen ? 8 : 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Stations only on the line being looked at. Every station of every
      // line at once is how a network map becomes unreadable.
      if (!chosen) continue;
      for (final point in points) {
        final at = Offset(point.dx * size.width, point.dy * size.height);
        canvas
          ..drawCircle(at, 5.5, Paint()..color = rim)
          ..drawCircle(
            at,
            5.5,
            Paint()
              ..color = colour
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_Network old) =>
      old.selected != selected || old.ground != ground || old.rim != rim;
}

// ── Slide 3 — storage ────────────────────────────────────────────────────

/// The city being put on the device: the plan colours in from left to
/// right while a ring fills, once, and stops.
///
/// The ring is the object and the map is what is going into it. Neither
/// slide beside this one has a circle on it, and neither of them moves on
/// arrival — this is the only slide where something *happens*, which is
/// right, because downloading is the only one of the three that is an
/// event rather than a state.
class _StoredCity extends StatelessWidget {
  const _StoredCity({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = context.reducedMotion;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: active ? 1 : 0),
      duration: reduced || !active
          ? Duration.zero
          : const Duration(milliseconds: 1400),
      curve: Curves.easeInOutCubic,
      builder: (context, value, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          _Bleed(
            child: CustomPaint(
              painter: _CityPlan(
                street: dark ? colors.hairline : colors.border,
                block: dark ? colors.surfaceMuted : colors.hairline,
                blockAlpha: dark ? 0.85 : 0.95,
                reveal: value,
                muted: colors.textTertiary.withValues(alpha: 0.18),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          Center(
            child: SizedBox(
              width: 168,
              height: 168,
              child: CustomPaint(
                painter: _DownloadRing(
                  track: colors.hairline,
                  ground: colors.background,
                  progress: value,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'İSTANBUL',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textTertiary,
                          letterSpacing: 1.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '48',
                            style: AppTextStyles.display.copyWith(
                              color: colors.textPrimary,
                              fontSize: 42,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'MB',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      // Says what the number means, and only once the ring
                      // has actually got there.
                      AnimatedOpacity(
                        opacity: value >= 0.999 ? 1 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.fieldValid,
                              size: 14,
                              color: colors.success,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'indirildi',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _Anchored(
            x: 0.5,
            top: 8,
            child: _Callout(
              colour: colors.brand,
              icon: AppIcons.emptyOffline,
              title: 'Uçak modunda bile açılır',
              detail: 'harita, hatlar, menüler · cihazınızda',
            ),
          ),
        ],
      ),
    );
  }
}

/// The ring: a quiet track, the brand's own gradient sweeping round it,
/// and a disc of the page colour behind the figure so the plan does not
/// run through the type.
class _DownloadRing extends CustomPainter {
  const _DownloadRing({
    required this.track,
    required this.ground,
    required this.progress,
  });

  final Color track;
  final Color ground;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 7;
    final rect = Rect.fromCircle(center: centre, radius: radius);

    canvas
      ..drawCircle(
        centre,
        radius - 2,
        Paint()..color = ground.withValues(alpha: 0.92),
      )
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9,
      );

    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [
            AppColors.gradientTop,
            AppColors.gradientMid,
            AppColors.gradientBottom,
            AppColors.gradientTop,
          ],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_DownloadRing old) =>
      old.progress != progress || old.track != track || old.ground != ground;
}

// ── Slide 4 — an answer ──────────────────────────────────────────────────

/// Pusula: a question, and the answer coming back out of the app's own
/// data.
///
/// **A conversation, not another map.** The three slides before this one
/// are drawings of the city; this one is about asking it something, so the
/// geometry is the one geometry a conversation has — turns, alternating
/// sides, the answer under the question. The city is still there, but
/// faint and behind, because on this slide it is the subject of the
/// sentence rather than the thing being looked at.
///
/// **The answer is never just text.** Every reply carries a real row from
/// the product — a business with its rating, a line with its journey time
/// — because that is the whole claim: this assistant answers from what is
/// inside the app, and it takes you there. A bubble with a paragraph in it
/// would be describing a chatbot, which is precisely what §8 says this is
/// not.
class _AssistantAnswer extends StatefulWidget {
  const _AssistantAnswer({required this.active});

  final bool active;

  @override
  State<_AssistantAnswer> createState() => _AssistantAnswerState();
}

/// One exchange: what was asked, what came back, and the row it came back
/// with.
typedef _Exchange = ({
  String question,
  String reply,
  IconData glyph,
  Color Function(AppCategoryColors, AppTransitColors) colour,
  String resultTitle,
  String resultDetail,
});

class _AssistantAnswerState extends State<_AssistantAnswer> {
  static const _exchanges = <_Exchange>[
    (
      question: 'Buralarda en iyi kahvaltı nerede?',
      reply: 'Yakınınızda üç yer var, en beğenileni bu:',
      glyph: AppIcons.categoryCafe,
      colour: _cafeColour,
      resultTitle: 'Kahve Durağı',
      resultDetail: '4,6 · 320 m · şu an açık',
    ),
    (
      question: 'Havalimanına nasıl giderim?',
      reply: 'Aktarmasız, tahmini 48 dakika:',
      glyph: AppIcons.transitMetro,
      colour: _metroColour,
      resultTitle: 'M4 · Kadıköy — Sabiha Gökçen',
      resultDetail: 'her 6 dakikada · en yakın durak 240 m',
    ),
    (
      question: 'Şu an açık eczane var mı?',
      reply: 'Bu gece nöbetçi olan tek eczane:',
      glyph: AppIcons.categoryPharmacy,
      colour: _pharmacyColour,
      resultTitle: 'Merkez Eczanesi',
      resultDetail: '850 m · sabah 08.00 çıkışına kadar açık',
    ),
  ];

  static Color _cafeColour(AppCategoryColors c, AppTransitColors _) => c.cafe;
  static Color _pharmacyColour(AppCategoryColors c, AppTransitColors _) =>
      c.pharmacy;
  static Color _metroColour(AppCategoryColors _, AppTransitColors t) => t.metro;

  int _asked = 0;

  void _ask(int index) {
    if (_asked == index) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _asked = index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final categories = dark
        ? const AppCategoryColors.dark()
        : const AppCategoryColors.light();
    final lines = dark
        ? const AppTransitColors.dark()
        : const AppTransitColors.light();
    final exchange = _exchanges[_asked];
    final accent = exchange.colour(categories, lines);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        _Bleed(
          child: CustomPaint(
            painter: _CityPlan(
              // Fainter than on the other slides: here the city is what is
              // being asked about, not what is being read.
              street: colors.hairline,
              block: colors.surfaceMuted,
              blockAlpha: dark ? 0.35 : 0.6,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: _QuestionBubble(text: exchange.question),
                ),
                const SizedBox(height: AppSpacing.space1 + 2),
                _ReplyBubble(
                  reply: exchange.reply,
                  glyph: exchange.glyph,
                  accent: accent,
                  resultTitle: exchange.resultTitle,
                  resultDetail: exchange.resultDetail,
                ),
                const SizedBox(height: AppSpacing.space2),
                // The other two questions, offered rather than described. A
                // slide that only says "you can ask it things" is asking to be
                // taken on faith; two real questions say what kind of thing it
                // answers, and tapping one answers it.
                Wrap(
                  spacing: AppSpacing.half + 2,
                  runSpacing: AppSpacing.half + 2,
                  children: [
                    for (final (index, other) in _exchanges.indexed)
                      if (index != _asked)
                        _SuggestionChip(
                          label: other.question,
                          onTap: () => _ask(index),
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

/// What the person asked: the brand gradient, right-aligned, the way an
/// outgoing message is drawn everywhere.
class _QuestionBubble extends StatelessWidget {
  const _QuestionBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 250),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space1 + 2,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.gradientTop, AppColors.gradientBottom],
          ),
          // Square on the corner it comes from, rounded everywhere else —
          // the detail that makes a rectangle read as speech.
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppRadii.card),
            topRight: Radius.circular(AppRadii.card),
            bottomLeft: Radius.circular(AppRadii.card),
            bottomRight: Radius.circular(AppRadii.small),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.gradientBottom.withValues(alpha: 0.28),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.onBrand),
        ),
      ),
    );
  }
}

/// What came back: who is speaking, one line of it, and the row that the
/// answer actually is.
class _ReplyBubble extends StatelessWidget {
  const _ReplyBubble({
    required this.reply,
    required this.glyph,
    required this.accent,
    required this.resultTitle,
    required this.resultDetail,
  });

  final String reply;
  final IconData glyph;
  final Color accent;
  final String resultTitle;
  final String resultDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.space2 - 2),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.hairline),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppRadii.card),
              topRight: Radius.circular(AppRadii.card),
              bottomLeft: Radius.circular(AppRadii.small),
              bottomRight: Radius.circular(AppRadii.card),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gradientBottom.withValues(alpha: 0.16),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.gradientTop,
                          AppColors.gradientBottom,
                        ],
                      ),
                    ),
                    child: const Icon(
                      AppIcons.assistant,
                      size: 13,
                      color: AppColors.onBrand,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.half + 2),
                  Text(
                    'PUSULA',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textTertiary,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.half + 2),
              Text(
                reply,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.space1),
              // The answer itself: the app's own row, not a sentence about
              // one. Tinted with the category or line colour, so it is
              // colour-coded exactly as it would be on the map.
              Container(
                padding: const EdgeInsets.all(AppSpacing.space1),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(AppRadii.small),
                      ),
                      child: Icon(glyph, size: 16, color: accent),
                    ),
                    const SizedBox(width: AppSpacing.space1),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            resultTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall
                                .weighted(FontWeight.w800)
                                .copyWith(color: colors.textPrimary),
                          ),
                          Text(
                            resultDetail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      AppIcons.forward,
                      size: 16,
                      color: colors.textTertiary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Another question you could ask, offered as a tap.
class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: '$label diye sorun',
      excludeSemantics: true,
      child: Material(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space1 + 4,
              vertical: AppSpacing.half + 2,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.assistant, size: 13, color: colors.accent),
                const SizedBox(width: AppSpacing.half + 2),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

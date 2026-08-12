import 'dart:math' as math;

import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/onboarding/presentation/widgets/city_canvas.dart'
    show CityStory;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// The top half of an intro slide: a loose stack of the app's own
/// interface, not a picture of a city.
///
/// **Every slide used to be the same photograph.** All three took one crop
/// of one map plan and stacked a different layer on it, so the flow read as
/// a single screen whose contents changed. Worse, a stock plan shows a
/// picture rather than the product: nothing on screen was a thing the app
/// actually draws.
///
/// So each slide is a collage of real fragments — the business card, the
/// filter chips, the line row, the download card — arranged loosely,
/// overlapping, one of them brought forward. That is the pattern every
/// serious onboarding uses, and it works because it is a promise the
/// product can keep: what you see here is what you get inside.
///
/// The pieces arrive one after another rather than together, which is what
/// gives the composition an order to read it in. Finite: it builds and
/// stops (§1.9), and under reduced motion it is simply already built.
class SlideCollage extends StatelessWidget {
  const SlideCollage({required this.story, required this.active, super.key});

  final CityStory story;

  /// A PageView builds every child up front; without this the collage
  /// would assemble itself two screens away and be over on arrival.
  final bool active;

  @override
  Widget build(BuildContext context) {
    return switch (story) {
      CityStory.discover => _Discover(active: active),
      CityStory.transit => _Transit(active: active),
      CityStory.offline => _Offline(active: active),
    };
  }
}

/// Shared entry: rises, fades, settles. Index sets the order.
extension _Enter on Widget {
  Widget enter(int index, {required bool active, required bool reduced}) {
    if (!active) return Opacity(opacity: 0, child: this);
    if (reduced) return this;
    return animate(delay: Duration(milliseconds: 120 + index * 130))
        .fadeIn(duration: 420.ms)
        .slideY(begin: 0.22, duration: 540.ms, curve: Curves.easeOutBack);
  }
}

/// A card in the collage. One radius, one tinted shadow, everywhere.
class _Piece extends StatelessWidget {
  const _Piece({required this.child, this.tilt = 0});

  final Widget child;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Transform.rotate(
      angle: tilt * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.space1 + 4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: colors.hairline),
          boxShadow: [
            BoxShadow(
              // Tinted to the ground, never flat black.
              color: AppColors.gradientBottom.withValues(alpha: 0.20),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.colour, this.icon});

  final String label;
  final Color colour;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space1 + 2,
        vertical: AppSpacing.half + 2,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: colour.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gradientBottom.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: colour),
            const SizedBox(width: AppSpacing.half + 2),
          ],
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Slide 1: a place, found.
class _Discover extends StatelessWidget {
  const _Discover({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = context.reducedMotion;
    final categories = Theme.of(context).brightness == Brightness.dark
        ? const AppCategoryColors.dark()
        : const AppCategoryColors.light();

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 30,
          child: _Piece(
            tilt: -1.2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // **The heading promises a map, so the collage shows
                // one.** Drawn rather than photographed: a few streets
                // and the category pins standing on them, which is what
                // the real map is made of and is a promise the product
                // can keep.
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.small),
                  child: SizedBox(
                    height: 104,
                    child: CustomPaint(
                      painter: _MapFragment(
                        street: colors.hairline,
                        ground: colors.surfaceMuted,
                        pins: const [
                          (AppIcons.categoryCafe, 0),
                          (AppIcons.categoryPharmacy, 1),
                          (AppIcons.categoryMarket, 2),
                        ],
                        pinColours: [
                          categories.cafe,
                          categories.pharmacy,
                          categories.market,
                        ],
                        rim: colors.surface,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            ),
          ).enter(0, active: active, reduced: reduced),
        ),
        Positioned(
          top: 126,
          left: 0,
          child: Row(
            children: [
              _Chip(
                label: 'ECZANE',
                colour: categories.pharmacy,
                icon: AppIcons.categoryPharmacy,
              ),
              const SizedBox(width: AppSpacing.half + 2),
              _Chip(
                label: 'KAFE',
                colour: categories.cafe,
                icon: AppIcons.categoryCafe,
              ),
            ],
          ).enter(1, active: active, reduced: reduced),
        ),
        Positioned(
          top: 182,
          left: 10,
          right: 34,
          child: _Piece(
            tilt: -1.4,
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: categories.cafe.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadii.small),
                  ),
                  child: Icon(
                    AppIcons.categoryCafe,
                    color: categories.cafe,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.space1 + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Kahve Durağı',
                        style: AppTextStyles.body
                            .weighted(FontWeight.w800)
                            .copyWith(color: colors.textPrimary),
                      ),
                      Text(
                        '4,6 · 320 m · şu an açık',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).enter(2, active: active, reduced: reduced),
        ),
        Positioned(
          top: 278,
          left: 58,
          right: 0,
          child: _Piece(
            tilt: 1.6,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: categories.pharmacy.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadii.small),
                  ),
                  child: Icon(
                    AppIcons.categoryPharmacy,
                    color: categories.pharmacy,
                    size: 18,
                  ),
                ),
                const SizedBox(width: AppSpacing.space1 + 2),
                Expanded(
                  child: Text(
                    'Merkez Eczanesi · nöbetçi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ).enter(2, active: active, reduced: reduced),
        ),
      ],
    );
  }
}

/// Slide 2: a line, and when it runs.
class _Transit extends StatelessWidget {
  const _Transit({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = context.reducedMotion;
    final lines = Theme.of(context).brightness == Brightness.dark
        ? const AppTransitColors.dark()
        : const AppTransitColors.light();

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 4,
          right: 40,
          child: _Piece(
            tilt: -1.2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: lines.metro,
                        borderRadius: BorderRadius.circular(AppRadii.small),
                      ),
                      child: Text(
                        'M4',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.onBrand,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.space1),
                    Expanded(
                      child: Text(
                        'Kadıköy - Sabiha Gökçen',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall
                            .weighted(FontWeight.w800)
                            .copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.half + 2),
                Text(
                  'İlk sefer 06.00 · son sefer 00.30 · her 6 dakikada',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ).enter(0, active: active, reduced: reduced),
        ),
        Positioned(
          top: 104,
          left: 46,
          right: 0,
          child: _Piece(
            tilt: 1.5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (name, colour) in [
                  ('Ayrılık Çeşmesi', lines.metro),
                  ('Ünalan', lines.tram),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: colour, width: 3),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space1),
                        Text(
                          name,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ).enter(1, active: active, reduced: reduced),
        ),
        Positioned(
          top: 208,
          left: 0,
          child: _Chip(
            label: 'EN YAKIN DURAK 240 M',
            colour: lines.metro,
            icon: AppIcons.location,
          ).enter(2, active: active, reduced: reduced),
        ),
      ],
    );
  }
}

/// Slide 3: the city, in your pocket.
class _Offline extends StatelessWidget {
  const _Offline({required this.active});

  final bool active;

  /// What the package actually contains, per §9. Three lines rather than
  /// a paragraph, and every one of them a thing the app opens without a
  /// connection.
  static const _contents = <(IconData, String)>[
    (AppIcons.exploreCity, 'Harita ve işletmeler'),
    (AppIcons.transitMetro, 'Hatlar ve sefer saatleri'),
    (AppIcons.cards, 'Menüler ve fiyatlar'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = context.reducedMotion;

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 26,
          child: _Piece(
            tilt: -1.2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.brand.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadii.small),
                      ),
                      child: Icon(
                        AppIcons.offlineMode,
                        size: 19,
                        color: colors.brand,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.space1 + 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'İstanbul paketi',
                            style: AppTextStyles.body
                                .weighted(FontWeight.w800)
                                .copyWith(color: colors.textPrimary),
                          ),
                          Text(
                            '48 MB · 12 Ağustos’ta güncellendi',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(AppIcons.fieldValid, size: 18, color: colors.success),
                  ],
                ),
                const SizedBox(height: AppSpacing.space1 + 2),
                Container(height: 1, color: colors.hairline),
                const SizedBox(height: AppSpacing.space1 + 2),
                for (final (icon, label) in _contents)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(icon, size: 15, color: colors.textSecondary),
                        const SizedBox(width: AppSpacing.space1),
                        Expanded(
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
              ],
            ),
          ).enter(0, active: active, reduced: reduced),
        ),
        Positioned(
          top: 216,
          left: 40,
          child: _Chip(
            label: 'UÇAK MODUNDA AÇILIR',
            colour: colors.brand,
            icon: AppIcons.emptyOffline,
          ).enter(1, active: active, reduced: reduced),
        ),
      ],
    );
  }
}

/// A few streets with pins standing on them: the product's map at
/// thumbnail size, drawn rather than photographed.
///
/// The first slide's heading promises a map and the collage had none in
/// it. This is the smallest honest version of one: two arterials, a couple
/// of side streets, and the category pins the real map uses.
class _MapFragment extends CustomPainter {
  const _MapFragment({
    required this.street,
    required this.ground,
    required this.pins,
    required this.pinColours,
    required this.rim,
  });

  final Color street;
  final Color ground;

  /// (glyph, which colour to use). A pin without its glyph is a dot, and
  /// the whole point of the category colours is that they arrive attached
  /// to a category.
  final List<(IconData, int)> pins;

  final List<Color> pinColours;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);

    final road = Paint()
      ..color = street
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Enough for the eye to read "map", not so much that a 104px card
    // turns into hatching.
    for (final (from, to, w) in <(Offset, Offset, double)>[
      (const Offset(-0.05, 0.62), const Offset(1.05, 0.34), 7),
      (const Offset(0.30, -0.05), const Offset(0.52, 1.05), 6),
      (const Offset(-0.05, 0.20), const Offset(0.40, 0.30), 3),
      (const Offset(0.62, 0.42), const Offset(1.05, 0.86), 3),
    ]) {
      road.strokeWidth = w;
      canvas.drawLine(
        Offset(from.dx * size.width, from.dy * size.height),
        Offset(to.dx * size.width, to.dy * size.height),
        road,
      );
    }

    for (final (index, at) in const <Offset>[
      Offset(0.22, 0.40),
      Offset(0.58, 0.66),
      Offset(0.82, 0.28),
    ].indexed) {
      final (glyph, colour) = pins[index % pins.length];
      _pin(
        canvas,
        Offset(at.dx * size.width, at.dy * size.height),
        pinColours[colour % pinColours.length],
        glyph,
      );
    }
  }

  /// The same teardrop the map itself draws, at this size.
  void _pin(Canvas canvas, Offset centre, Color colour, IconData glyph) {
    const r = 9.0;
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
      ..drawPath(path, Paint()..color = colour)
      ..drawPath(
        path,
        Paint()
          ..color = rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

    final glyphPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(glyph.codePoint),
        style: TextStyle(
          fontSize: 9,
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
  bool shouldRepaint(_MapFragment old) => old.pinColours != pinColours;
}

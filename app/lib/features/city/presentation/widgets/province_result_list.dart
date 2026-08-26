import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/core/utils/turkish_fold.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

/// Matches for what is being typed, inside the picker's panel with the
/// country still visible behind it.
///
/// The version this replaces swapped the whole screen for a list on the
/// first keystroke: press "m" and Turkey disappeared, to be replaced by a
/// column containing Mersin. The map is the thing being searched — throwing
/// it away to show the answer means you can no longer see where the answer
/// *is*.
///
/// **Bare, now.** It used to carry its own frosted panel and float above the
/// search field; it is a section of one panel instead, because two sheets of
/// glass stacked on each other cost two full GPU passes to look like one
/// (§10) and read as two unrelated objects.
///
/// Sized to its contents up to a ceiling, so one match is a single row and
/// twenty is a scrollable section that still leaves most of the map showing.
class ProvinceResultList extends StatelessWidget {
  const ProvinceResultList({
    required this.provinces,
    required this.query,
    required this.onTap,
    required this.maxHeight,
    super.key,
  });

  final List<Province> provinces;
  final String query;
  final void Function(Province province) onTap;

  /// The most of the screen this may ever take. Above it the section stops
  /// growing and starts scrolling: the point of the panel is that the map
  /// survives.
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final still = context.reducedMotion;

    if (provinces.isEmpty) return _NoMatch(query: query);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: AnimationLimiter(
        key: ValueKey(provinces.length),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
          shrinkWrap: true,
          itemCount: provinces.length,
          itemBuilder: (context, index) => AnimationConfiguration.staggeredList(
            position: index,
            duration: still ? Duration.zero : const Duration(milliseconds: 220),
            child: SlideAnimation(
              verticalOffset: still ? 0 : 12,
              child: FadeInAnimation(
                child: ResultRow(
                  province: provinces[index],
                  query: query,
                  onTap: onTap,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One match.
///
/// The plate code sits in a badge on the left, because every province has
/// one and everyone knows their own — it is the fastest thing to scan a
/// list of 81 by. The part of the name that was typed is picked out in the
/// text, so a result answers *why* it matched.
class ResultRow extends StatefulWidget {
  const ResultRow({
    required this.province,
    required this.query,
    required this.onTap,
    super.key,
  });

  final Province province;
  final String query;
  final void Function(Province province) onTap;

  @override
  State<ResultRow> createState() => _ResultRowState();
}

class _ResultRowState extends State<ResultRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final open = widget.province.isOpen;
    final still = context.reducedMotion;

    return Semantics(
      button: true,
      label: open
          ? '${widget.province.name}, açık'
          : '${widget.province.name}, yakında açılacak',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () => widget.onTap(widget.province),
        child: AnimatedScale(
          scale: _pressed && !still ? 0.975 : 1,
          duration: still ? Duration.zero : const Duration(milliseconds: 120),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space2 + 2,
              vertical: 10,
            ),
            child: Row(
              children: [
                PlateBadge(code: widget.province.id, open: open),
                const SizedBox(width: AppSpacing.space2 - 2),
                Expanded(
                  child: HighlightedName(
                    name: widget.province.name,
                    query: widget.query,
                    colour: open ? colors.textPrimary : colors.textSecondary,
                  ),
                ),
                if (open)
                  Icon(AppIcons.proceed, size: 18, color: colors.brand)
                else
                  Text(
                    'yakında',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textTertiary,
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

/// The plate code, in a badge. Brand-filled for the province you can enter.
///
/// **The one place open-ness still shows as colour**, and it belongs here
/// rather than on the map: a row is read one at a time and has a name beside
/// it, so a filled badge is a fact about that row. The same fill spread
/// across a province on the country map was an answer to a question nobody
/// had asked yet.
class PlateBadge extends StatelessWidget {
  const PlateBadge({required this.code, required this.open, super.key});

  final String code;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 38,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: open ? colors.brand : colors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadii.small - 4),
      ),
      child: Text(
        code,
        style: AppTextStyles.labelSmall.copyWith(
          color: open ? colors.onBrand : colors.textTertiary,
        ),
      ),
    );
  }
}

/// The name, with the typed part carried in a heavier weight.
///
/// Folded matching means the highlight cannot be found by a plain
/// `indexOf` — someone typing "sirnak" has to see it land on "Şırnak". The
/// span is located by folding a growing prefix until the lengths line up,
/// which handles the letters that fold one-to-one. Anything stranger falls
/// back to no highlight rather than to a wrong one.
class HighlightedName extends StatelessWidget {
  const HighlightedName({
    required this.name,
    required this.query,
    required this.colour,
    super.key,
  });

  final String name;
  final String query;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final base = AppTextStyles.body.copyWith(color: colour);
    final span = _match(name, query);

    if (span == null) {
      return Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: base,
      );
    }
    // Text.rich rather than RichText: it inherits the ambient text scale
    // and is what `find.text(..., findRichText: true)` can see.
    return Text.rich(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      TextSpan(
        style: base,
        children: [
          TextSpan(text: name.substring(0, span.start)),
          TextSpan(
            text: name.substring(span.start, span.end),
            // .weighted rather than setting the weight field directly:
            // these are variable fonts, and that field alone picks a face
            // that does not exist, leaving the text at the axis default.
            // §10 says so and typography_weight_test.dart enforces it — by
            // scanning the source, which is why this comment is worded
            // around the name rather than quoting it.
            style: base
                .copyWith(color: context.colors.textPrimary)
                .weighted(FontWeight.w800),
          ),
          TextSpan(text: name.substring(span.end)),
        ],
      ),
    );
  }

  /// Where the query lands in the original spelling, or null.
  static _Span? _match(String name, String query) {
    final needle = foldTurkish(query);
    if (needle.isEmpty) return null;
    final folded = foldTurkish(name);
    final at = folded.indexOf(needle);
    if (at < 0) return null;
    // Every letter this app folds maps one code unit to one, so the folded
    // offsets are the original offsets. Guarding on length keeps that from
    // becoming a silent assumption.
    if (folded.length != name.length) return null;
    return _Span(at, at + needle.length);
  }
}

class _Span {
  const _Span(this.start, this.end);
  final int start;
  final int end;
}

class _NoMatch extends StatelessWidget {
  const _NoMatch({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space2 + 2,
        vertical: AppSpacing.space2 + 2,
      ),
      child: Row(
        children: [
          Icon(AppIcons.emptyNoResults, size: 18, color: colors.textTertiary),
          const SizedBox(width: AppSpacing.space1 + 4),
          Expanded(
            child: Text(
              '"$query" diye bir il yok',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

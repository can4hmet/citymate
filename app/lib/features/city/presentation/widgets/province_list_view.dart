import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/widgets/province_result_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

/// The 81 provinces as a list, with a letter rail to jump by.
///
/// **The list is not a fallback.** §4 requires it to do everything the map
/// does, because a map is unusable with a screen reader and hard work in
/// sunlight. What it has that the map cannot have is order: eighty-one names
/// in Turkish alphabetical order, ruled into letters, with a rail down the
/// right-hand side that goes straight to one.
///
/// The rail is the reason this is a list rather than a long scroll. Eighty-one
/// names are grouped by initial. The rail and list share row measurements
/// so a wrapped name never changes which section the next shortcut reaches.
class ProvinceListView extends StatefulWidget {
  const ProvinceListView({
    required this.provinces,
    required this.query,
    required this.topInset,
    required this.bottomInset,
    required this.onTap,
    super.key,
  });

  final List<Province> provinces;
  final String query;
  final double topInset;
  final double bottomInset;
  final void Function(Province province) onTap;

  @override
  State<ProvinceListView> createState() => _ProvinceListViewState();
}

class _ProvinceListViewState extends State<ProvinceListView> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<_Entry> get _entries {
    final entries = <_Entry>[];
    String? current;
    for (final province in widget.provinces) {
      final letter = province.name.characters.first.toUpperCase();
      if (letter != current) {
        current = letter;
        entries.add(_Entry.letter(letter));
      }
      entries.add(_Entry.province(province));
    }
    return entries;
  }

  void _jumpTo(
    String letter,
    List<_Entry> entries,
    double Function(_Entry) extent,
  ) {
    var offset = 0.0;
    for (final entry in entries) {
      if (entry.province == null && entry.letter == letter) break;
      offset += extent(entry);
    }
    unawaited(HapticFeedback.selectionClick());
    final target = offset.clamp(0.0, _scroll.position.maxScrollExtent);
    if (context.reducedMotion) {
      _scroll.jumpTo(target);
      return;
    }
    unawaited(
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final still = context.reducedMotion;

    if (widget.provinces.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: widget.topInset),
        child: AppEmptyState(
          variant: AppEmptyStateVariant.noResults,
          title: 'Böyle bir şehir yok',
          message:
              '"${widget.query}" ile eşleşen bir il bulamadık. '
              'Yazımı değiştirip yeniden deneyin.',
        ),
      );
    }

    final entries = _entries;
    final letters = [
      for (final entry in entries)
        if (entry.province == null) entry.letter,
    ];

    final scaler = MediaQuery.textScalerOf(context);
    final letterHeight = math.max<double>(
      48,
      (scaler.scale(12) * 1.3).ceilToDouble() + 24,
    );
    final endInset = letters.length > 3
        ? AppSpacing.space5 + AppSpacing.space2
        : AppSpacing.space2;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure only names the list or a jump asks for. Discard these
        // measurements when the available width or inherited font changes.
        final rowWidth = constraints.maxWidth - AppSpacing.space2 - endInset;
        final textWidth =
            rowWidth - _ProvinceRow.insets - PlateBadge.widthFor(scaler);
        final direction = Directionality.of(context);
        final heights = <String, double>{};
        double extent(_Entry entry) {
          final name = entry.province?.name;
          if (name == null) return letterHeight;
          return heights.putIfAbsent(name, () {
            final painter = TextPainter(
              text: TextSpan(text: name, style: AppTextStyles.bodyLarge),
              textScaler: scaler,
              textDirection: direction,
            )..layout(maxWidth: math.max<double>(1, textWidth));
            final height = painter.height.ceilToDouble();
            painter.dispose();
            return math.max<double>(64, height + AppSpacing.space2);
          });
        }

        return Stack(
          children: [
            AnimationLimiter(
              key: ValueKey(widget.query),
              child: ListView.builder(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.space2,
                  widget.topInset,
                  // Room for the rail, so a long name never runs under it.
                  endInset,
                  widget.bottomInset +
                      AppSpacing.space2 +
                      MediaQuery.viewInsetsOf(context).bottom,
                ),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return AnimationConfiguration.staggeredList(
                    position: index,
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    child: SlideAnimation(
                      verticalOffset: still ? 0 : 18,
                      child: FadeInAnimation(
                        child: SizedBox(
                          height: extent(entry),
                          child: entry.province == null
                              ? _LetterRule(letter: entry.letter)
                              : _ProvinceRow(
                                  province: entry.province!,
                                  onTap: widget.onTap,
                                ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // The rail earns its space only when there is something to jump
            // past. Filtered down to two letters it is a tall empty pill beside
            // a short list.
            if (letters.length > 3)
              Positioned(
                top: widget.topInset,
                bottom: widget.bottomInset,
                right: 2,
                child: _LetterRail(
                  letters: letters,
                  onPick: (letter) => _jumpTo(letter, entries, extent),
                ),
              ),
          ],
        );
      },
    );
  }
}

@immutable
class _Entry {
  const _Entry.letter(this.letter) : province = null;
  const _Entry.province(Province this.province) : letter = '';

  final String letter;
  final Province? province;
}

class _LetterRule extends StatelessWidget {
  const _LetterRule({required this.letter});

  final String letter;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space1,
        AppSpacing.space1,
      ),
      child: Row(
        children: [
          Text(
            letter,
            style: AppTextStyles.label.copyWith(
              color: colors.textSecondary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: AppSpacing.space1 + 2),
          Expanded(
            child: Divider(height: 1, thickness: 1, color: colors.hairline),
          ),
        ],
      ),
    );
  }
}

/// One province, as a row you can hit with a thumb.
class _ProvinceRow extends StatefulWidget {
  const _ProvinceRow({required this.province, required this.onTap});

  static const double horizontal = AppSpacing.space1 + 4;
  static const double gap = AppSpacing.space2 - 2;
  static const iconSize = 18.0;
  static const double insets = 2 * (horizontal + 1) + gap + iconSize;

  final Province province;
  final void Function(Province province) onTap;

  @override
  State<_ProvinceRow> createState() => _ProvinceRowState();
}

class _ProvinceRowState extends State<_ProvinceRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final still = context.reducedMotion;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      label: widget.province.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () => widget.onTap(widget.province),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: AnimatedContainer(
            duration: still ? Duration.zero : const Duration(milliseconds: 130),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(
              horizontal: _ProvinceRow.horizontal,
            ),
            decoration: BoxDecoration(
              color: _pressed
                  ? colors.surface.withValues(alpha: isDark ? 0.9 : 1)
                  : colors.surface.withValues(alpha: isDark ? 0.45 : 0.7),
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(
                color: _pressed
                    ? AppColors.gradientMid.withValues(alpha: 0.5)
                    : colors.hairline,
              ),
            ),
            child: Row(
              children: [
                PlateBadge(code: widget.province.id),
                const SizedBox(width: _ProvinceRow.gap),
                Expanded(
                  child: Text(
                    widget.province.name,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  AppIcons.forward,
                  size: _ProvinceRow.iconSize,
                  color: colors.accent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The alphabet, down the right-hand edge.
class _LetterRail extends StatelessWidget {
  const _LetterRail({required this.letters, required this.onPick});

  final List<String> letters;
  final void Function(String letter) onPick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      container: true,
      label: 'Harfe git',
      child: Container(
        width: 46,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: isDark ? 0.5 : 0.75),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: colors.hairline),
        ),
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            children: [
              for (final letter in letters)
                Semantics(
                  button: true,
                  label: '$letter harfine git',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPick(letter),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Center(
                        child: ExcludeSemantics(
                          child: Text(
                            letter,
                            style: AppTextStyles.label.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

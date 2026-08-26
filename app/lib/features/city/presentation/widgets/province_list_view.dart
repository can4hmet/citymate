import 'dart:async';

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
/// rows is four screens of flicking; a letter is one touch. Every row is a
/// fixed height so the jump can be computed rather than searched for.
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

  /// Fixed, so a letter's position is arithmetic rather than a search.
  static const double _rowExtent = 64;
  static const double _letterExtent = 48;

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

  void _jumpTo(String letter, List<_Entry> entries) {
    var offset = 0.0;
    for (final entry in entries) {
      if (entry.province == null && entry.letter == letter) break;
      offset += entry.province == null ? _letterExtent : _rowExtent;
    }
    unawaited(HapticFeedback.selectionClick());
    unawaited(
      _scroll.animateTo(
        offset.clamp(0, _scroll.position.maxScrollExtent),
        duration: context.reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 320),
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
              AppSpacing.space5,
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
                      height: entry.province == null
                          ? _letterExtent
                          : _rowExtent,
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
              onPick: (letter) => _jumpTo(letter, entries),
            ),
          ),
      ],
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
    final open = widget.province.isOpen;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: AnimatedContainer(
            duration: still ? Duration.zero : const Duration(milliseconds: 130),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space1 + 4,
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
                PlateBadge(code: widget.province.id, open: open),
                const SizedBox(width: AppSpacing.space2 - 2),
                Expanded(
                  child: Text(
                    widget.province.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: open ? colors.textPrimary : colors.textSecondary,
                    ),
                  ),
                ),
                if (open)
                  Icon(AppIcons.forward, size: 18, color: colors.brand)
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
        width: 26,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: isDark ? 0.5 : 0.75),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: colors.hairline),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final letter in letters)
              Semantics(
                button: true,
                label: '$letter harfine git',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPick(letter),
                  child: SizedBox(
                    width: 26,
                    child: Center(
                      child: Text(
                        letter,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textTertiary,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The search box on the city picker.
///
/// Not `AppTextField` or `NeonField`, and the difference is not decoration.
/// Both of those put a label on its own line above the box, which is right
/// for a form — a filled-in field with no label left to read is a real
/// failure — and wrong here. There is one input on this screen, its purpose
/// is written in the placeholder and drawn in the icon beside it, and a
/// stacked label would cost a line of a screen whose subject is a map.
///
/// A pill rather than a rounded rectangle, for the same reason: it reads as
/// a search bar rather than as the first row of a form that is not there.
class CitySearchField extends StatelessWidget {
  const CitySearchField({
    required this.controller,
    required this.onChanged,
    super.key,
    this.focusNode,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
        child: Row(
          children: [
            Icon(AppIcons.search, size: 20, color: colors.textTertiary),
            const SizedBox(width: AppSpacing.space1 + 4),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: AppTextStyles.body.copyWith(color: colors.textPrimary),
                cursorColor: colors.brand,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.space2 - 2,
                  ),
                  hintText: 'Şehir arayın',
                  hintStyle: AppTextStyles.body.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ),
            ),
            // Present only when there is something to clear, so the row does
            // not carry a permanently dead control (§1.6).
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                if (value.text.isEmpty) return const SizedBox(width: 4);
                return Semantics(
                  button: true,
                  label: 'Aramayı temizle',
                  child: InkWell(
                    onTap: () {
                      controller.clear();
                      onChanged('');
                    },
                    borderRadius: BorderRadius.circular(999),
                    // 44 square, which is the floor §1.6 sets, even though
                    // the glyph inside it is 18.
                    child: SizedBox(
                      width: 44,
                      height: 44,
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

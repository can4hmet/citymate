import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The one quiet line of links to the documents §12 requires to be reachable.
///
/// Small print, and deliberately so. These have to be findable — the spec
/// requires it and store review checks for it — but nobody opens a city
/// guide to read a privacy policy, and three full-width rows under a heading
/// made the app's front door look like a terms-and-conditions index. One
/// wrapped line at the foot of the screen is present, findable, and not
/// competing with the thing the screen is actually for.
class LegalFooter extends StatelessWidget {
  const LegalFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final documents = LegalDocuments.byId.values.toList();

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.space1,
      runSpacing: AppSpacing.half,
      children: [
        for (var i = 0; i < documents.length; i++) ...[
          if (i > 0)
            Text(
              '·',
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textTertiary,
              ),
            ),
          InkWell(
            onTap: () =>
                context.push(AppRoutes.legalDocumentPath(documents[i].id)),
            child: Padding(
              // Keeps the tap target at 44px tall even though the text is
              // 14px — §1.6's floor applies to small print too.
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.space1 + 4,
                horizontal: AppSpacing.half,
              ),
              child: Text(
                documents[i].title,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.textTertiary,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.hairline,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

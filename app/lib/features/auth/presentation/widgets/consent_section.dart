import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// What the user is agreeing to at sign-up.
///
/// §12 sets the shape of this and it is not cosmetic:
///
/// * **No box arrives ticked.** Consent has to be an act.
/// * Every referenced document is **openable from here**, before agreeing.
///
/// **The optional marketing box is not here, and its absence is the point
/// §12 was making.** The rule is that mandatory and optional consents are
/// collected *separately* — it never required both to be collected on the
/// same screen, and putting them side by side is the closest a form can
/// get to bundling them without actually doing it: two identical
/// checkboxes, one blocking the button and one not, read as one wall of
/// consent to tick through.
///
/// There is also nothing to consent to yet. Campaign notifications are a
/// later version (§14), and §4 already puts their switch in Ayarlar →
/// Bildirimler, where the person can answer once they have seen what the
/// app sends them and where they can withdraw it just as easily. Asking on
/// the account form buys a permission the product cannot use, at the
/// moment someone is least able to judge it. Sign-up records the consent
/// as not given; the switch is the only place it is ever turned on.
class ConsentSection extends StatefulWidget {
  const ConsentSection({
    required this.acceptedRequired,
    required this.onRequiredChanged,
    super.key,
    this.enabled = true,
    this.showRequiredError = false,
  });

  /// Terms + Privacy + KVKK, as one act. They are grouped because all
  /// three are conditions of using the service at all, so splitting them
  /// into three checkboxes would imply a choice that does not exist.
  final bool acceptedRequired;

  final ValueChanged<bool> onRequiredChanged;
  final bool enabled;

  /// Set after a submit attempt with the mandatory box unticked.
  final bool showRequiredError;

  @override
  State<ConsentSection> createState() => _ConsentSectionState();
}

class _ConsentSectionState extends State<ConsentSection> {
  /// Owned by the state, not created in build. A recogniser built during
  /// build is never disposed, and this widget rebuilds on every keystroke
  /// in the form above it — §1.9 asks for listeners to be cleaned up
  /// rather than accumulated.
  final _recognizers = <String, TapGestureRecognizer>{};

  @override
  void dispose() {
    for (final recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ConsentTile(
          value: widget.acceptedRequired,
          onChanged: widget.enabled ? widget.onRequiredChanged : null,
          hasError: widget.showRequiredError && !widget.acceptedRequired,
          semanticLabel:
              'Kullanım Koşulları, Gizlilik Politikası ve KVKK Aydınlatma '
              'Metnini kabul ediyorum. Zorunlu.',
          content: Text.rich(
            TextSpan(
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textSecondary,
                height: 1.5,
              ),
              children: [
                _documentLink(
                  context,
                  'Kullanım Koşulları',
                  LegalDocuments.termsId,
                ),
                const TextSpan(text: ', '),
                _documentLink(
                  context,
                  'Gizlilik Politikası',
                  LegalDocuments.privacyId,
                ),
                const TextSpan(text: ' ve '),
                _documentLink(
                  context,
                  'KVKK Aydınlatma Metni',
                  LegalDocuments.kvkkId,
                ),
                const TextSpan(text: "'ni kabul ediyorum."),
              ],
            ),
          ),
        ),
        if (widget.showRequiredError && !widget.acceptedRequired)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.space1,
              top: AppSpacing.half,
            ),
            child: Text(
              'Devam edebilmek için bu onay gereklidir.',
              style: AppTextStyles.bodySmall.copyWith(color: colors.error),
            ),
          ),
      ],
    );
  }

  TextSpan _documentLink(BuildContext context, String label, String id) {
    final colors = context.colors;
    return TextSpan(
      text: label,
      // **Same size and one weight step up, not two.** These were set at
      // `body` w800 inside a `bodySmall` w500 sentence: a point larger and
      // three weights heavier than the words around them, which on a dark
      // sheet turned the consent block into three bold slabs with "'ni
      // kabul ediyorum" trailing off in grey. A link has to be findable,
      // not louder than the sentence containing it — and mismatched sizes
      // inside one paragraph also break the baseline.
      style: AppTextStyles.bodySmall
          .weighted(FontWeight.w700)
          .copyWith(
            color: colors.textPrimary,
            decoration: TextDecoration.underline,
            decorationColor: colors.border,
          ),
      recognizer: _recognizers.putIfAbsent(
        id,
        () =>
            TapGestureRecognizer()
              ..onTap = () => context.push(AppRoutes.legalDocumentPath(id)),
      ),
    );
  }
}

class _ConsentTile extends StatelessWidget {
  const _ConsentTile({
    required this.value,
    required this.onChanged,
    required this.content,
    required this.hasError,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget content;
  final bool hasError;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onChanged != null;

    return Semantics(
      checked: value,
      enabled: enabled,
      label: semanticLabel,
      // The text contains tappable links, so the row itself must not be
      // one big button — that would swallow the links. Only the checkbox
      // toggles, and the label is read out by Semantics instead.
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            // Left-aligned inside the 44x44 target rather than centred. A
            // centred 22px box starts 11px in, which pushed the whole
            // consent block off the left edge every other control on the
            // form sits on — small, but it is the kind of misalignment that
            // makes a screen look assembled rather than designed.
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: value,
                  onChanged: enabled ? (v) => onChanged!(v ?? false) : null,
                  side: BorderSide(
                    color: hasError ? colors.error : colors.border,
                    width: 1.5,
                  ),
                  activeColor: colors.brand,
                  checkColor: colors.onBrand,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.small / 2),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.space1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space1 + 3),
              child: ExcludeSemantics(child: content),
            ),
          ),
        ],
      ),
    );
  }
}

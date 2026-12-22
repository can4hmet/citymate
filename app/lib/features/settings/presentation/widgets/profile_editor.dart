import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/neon_field.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/settings/application/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> editProfile(
  BuildContext context,
  WidgetRef ref,
  SettingsProfile profile,
) async {
  final session = ref.read(authControllerProvider);
  if (session.user?.id != profile.user.id ||
      session.needsRegistration ||
      session.requiresPasswordReset) {
    return;
  }
  final saved = await showAppBottomSheet<bool>(
    context: context,
    // A sheet drag calls Navigator.pop directly, bypassing PopScope.
    // Keep this form on explicit actions, outside taps and system back.
    enableDrag: false,
    builder: (_) =>
        _ProfileEditor(session: session, name: profile.user.displayName),
  );
  if ((saved ?? false) &&
      context.mounted &&
      (ModalRoute.isCurrentOf(context) ?? false) &&
      identical(ref.read(authControllerProvider), session)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Görünen adınız güncellendi.')),
    );
  }
}

class _ProfileEditor extends ConsumerStatefulWidget {
  const _ProfileEditor({required this.session, required this.name});

  final AuthState session;
  final String name;

  @override
  ConsumerState<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends ConsumerState<_ProfileEditor> {
  late final _name = TextEditingController(text: widget.name);
  bool _saving = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canSave =>
      !_saving &&
      _name.text.trim() != widget.name.trim() &&
      validateDisplayName(_name.text) == null;

  Future<void> _save() async {
    if (!_canSave || ModalRoute.isCurrentOf(context) != true) return;
    setState(() {
      _failure = null;
      _saving = true;
    });
    FocusScope.of(context).unfocus();
    try {
      await ref
          .read(profileControllerProvider.notifier)
          .save(widget.session, _name.text.trim());
      if (!mounted ||
          !identical(ref.read(authControllerProvider), widget.session)) {
        return;
      }
      final route = ModalRoute.of(context)!;
      if (route.isCurrent) {
        Navigator.of(context).pop(true);
      } else if (route.isActive) {
        route.navigator?.removeRoute(route);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure = error is NetworkFailure
            ? 'İnternet bağlantınızı kontrol edip tekrar deneyin.'
            : 'Adınız kaydedilemedi. Tekrar deneyin.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!identical(ref.watch(authControllerProvider), widget.session)) {
      // Remove exactly this sheet, including when another route covers it.
      final route = ModalRoute.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
      return const SizedBox.shrink();
    }
    return PopScope<bool>(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Profil bilgileri',
                  style: AppTextStyles.headingLarge.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.space2),
              NeonField(
                label: 'Görünen ad',
                controller: _name,
                enabled: !_saving,
                leadingIcon: AppIcons.person,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.done,
                errorText: _failure ?? validateDisplayName(_name.text),
                onChanged: (_) => setState(() => _failure = null),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: AppSpacing.space3),
              PulseButton(
                label: 'Kaydet',
                isLoading: _saving,
                onPressed: _canSave ? _save : null,
              ),
              const SizedBox(height: AppSpacing.half),
              PulseButton(
                label: 'Vazgeç',
                variant: PulseButtonVariant.quiet,
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

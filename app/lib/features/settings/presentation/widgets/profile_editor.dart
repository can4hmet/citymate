import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/neon_field.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/settings/application/profile_controller.dart';
import 'package:citymate/features/settings/data/avatar_picker.dart';
import 'package:citymate/features/settings/presentation/widgets/profile_avatar_view.dart';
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
    builder: (_) => _ProfileEditor(session: session, user: profile.user),
  );
  if ((saved ?? false) &&
      context.mounted &&
      (ModalRoute.isCurrentOf(context) ?? false) &&
      identical(ref.read(authControllerProvider), session)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profiliniz güncellendi.')),
    );
  }
}

class _ProfileEditor extends ConsumerStatefulWidget {
  const _ProfileEditor({required this.session, required this.user});

  final AuthState session;
  final AppUser user;

  @override
  ConsumerState<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends ConsumerState<_ProfileEditor> {
  late final _name = TextEditingController(text: widget.user.displayName);
  late ProfileAvatar? _photo = widget.user.avatar;
  bool _picking = false;
  bool _saving = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _busy => _saving || _picking;
  bool get _canSave =>
      !_busy &&
      (_name.text.trim() != widget.user.displayName.trim() ||
          _photo != widget.user.avatar) &&
      validateDisplayName(_name.text) == null;

  bool get _sameSession =>
      mounted && identical(ref.read(authControllerProvider), widget.session);

  Future<void> _choose() async {
    if (_busy || !_sameSession || ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _picking = true;
      _failure = null;
    });
    try {
      final selected = await ref.read(avatarPickerProvider)();
      if (_sameSession && selected != null) _photo = selected;
    } on Object catch (error) {
      if (!_sameSession) return;
      _failure = switch (error) {
        AvatarPickerFailure.denied =>
          'Fotoğraf seçmek için cihaz ayarlarından izin verin.',
        AvatarPickerFailure.tooLarge =>
          'Fotoğraf çok büyük. Daha küçük bir görsel seçin (en fazla 12 MB).',
        AvatarPickerFailure.invalid =>
          'Görsel okunamadı. Başka bir fotoğraf seçin.',
        _ => 'Galeri açılamadı. Tekrar deneyin.',
      };
    } finally {
      if (_sameSession) setState(() => _picking = false);
    }
  }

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
          .save(widget.session, _name.text.trim(), _photo);
      if (!mounted || !_sameSession) return;
      final route = ModalRoute.of(context)!;
      if (route.isCurrent) {
        Navigator.of(context).pop(true);
      } else if (route.isActive) {
        route.navigator?.removeRoute(route);
      }
    } on Object catch (error) {
      if (!_sameSession) return;
      setState(() {
        _saving = false;
        _failure = error is NetworkFailure
            ? 'İnternet bağlantınızı kontrol edip tekrar deneyin.'
            : 'Profiliniz kaydedilemedi. Tekrar deneyin.';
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
    // The frosted sheet can be darker than the solid light error surface.
    final warning = Theme.of(context).brightness == Brightness.light
        ? context.colors.textPrimary
        : context.colors.error;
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
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Profil bilgileri',
                        style: AppTextStyles.body
                            .weighted(FontWeight.w800)
                            .copyWith(
                              color: context.colors.textPrimary,
                              fontSize: 21,
                              letterSpacing: -.65,
                            ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Vazgeç',
                    icon: const Icon(AppIcons.clearSearch, size: 21),
                    color: context.colors.textPrimary,
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space2),
              Row(
                children: [
                  ProfileAvatarView(name: _name.text, avatar: _photo),
                  const SizedBox(width: AppSpacing.space1),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton(
                          onPressed: _busy ? null : _choose,
                          child: _picking
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    semanticsLabel: 'Fotoğraf yükleniyor',
                                  ),
                                )
                              : Text(
                                  _photo == null ? 'Fotoğraf seç' : 'Değiştir',
                                  style: AppTextStyles.label.copyWith(
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                        ),
                        if (_photo != null)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _photo = null;
                                    _failure = null;
                                  }),
                            child: Text(
                              'Kaldır',
                              style: AppTextStyles.label.copyWith(
                                color: warning,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space2),
              NeonField(
                label: 'Görünen ad',
                controller: _name,
                enabled: !_busy,
                leadingIcon: AppIcons.person,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.done,
                errorText: validateDisplayName(_name.text),
                onChanged: (_) => setState(() => _failure = null),
                onSubmitted: (_) => _save(),
              ),
              if (_failure case final error?) ...[
                const SizedBox(height: AppSpacing.space1),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: warning,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.space3),
              PulseButton(
                label: 'Kaydet',
                isLoading: _saving,
                onPressed: _canSave ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

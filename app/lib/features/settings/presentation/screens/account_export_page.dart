import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/data/account_export.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccountExportPage extends ConsumerWidget {
  const AccountExportPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    final destination = Theme.of(context).platform == TargetPlatform.iOS
        ? 'Dosyayı kaydedeceğin klasörü seç.'
        : 'Dosya adını ve kayıt konumunu seç.';
    return SettingsPage(
      title: 'Verilerimi indir',
      emblem: const SettingsCategoryIcon(
        icon: AppIcons.offlineMode,
        tint: AppColors.settingsBlue,
      ),
      children: [
        if (mayExport(session)) ...[
          SettingsGroup(
            title: 'Dosyada neler var?',
            footnote:
                'Kişisel verilerin tek bir JSON dosyasına kaydedilir. '
                'Güvenli bir yerde sakla. $destination',
            children: const [
              SettingsRow(
                label: 'Profil ve iletişim',
                subtitle:
                    'Profilin, fotoğrafın, doğrulanmış iletişim bilgilerin '
                    've bağlı hesap sağlayıcılarının adları.',
              ),
              SettingsRow(
                label: 'Tercihler ve güvenlik',
                subtitle:
                    'Onayların, konum tercihin, oturum özeti ve '
                    'iki adımlı doğrulama durumu.',
              ),
              SettingsRow(
                label: 'Yorumlar ve engeller',
                subtitle:
                    'Kendi yorumların ve isim içermeyen engel kayıtların.',
              ),
              SettingsRow(
                label: 'Sorun bildirimleri',
                subtitle:
                    'Hesabından gönderdiğin açıklamalar, kayıt numaraları ve durumları.',
              ),
            ],
          ),
          _SaveAction(key: ObjectKey(session.sessionKey), session: session),
        ] else
          SettingsGroup(
            children: [
              if (session is AuthGuest)
                SettingsRow(
                  label: 'Giriş yapın',
                  subtitle: 'Verilerini indirmek için hesabına giriş yap.',
                  onTap: () => openSignIn(context),
                )
              else
                const SettingsRow(label: 'Önce hesap doğrulamasını tamamla.'),
            ],
          ),
      ],
    );
  }
}

class _SaveAction extends ConsumerStatefulWidget {
  const _SaveAction({required this.session, super.key});

  final AuthState session;

  @override
  ConsumerState<_SaveAction> createState() => _SaveActionState();
}

class _SaveActionState extends ConsumerState<_SaveAction> {
  bool _saving = false;
  ExportResult? _result;

  bool _active() {
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return false;
    final current = ref.read(authControllerProvider);
    return mayExport(current) &&
        identical(current.sessionKey, widget.session.sessionKey);
  }

  Future<void> _save() async {
    if (_saving || !_active()) return;
    setState(() {
      _saving = true;
      _result = null;
    });
    final result = await ref
        .read(accountExporterProvider)
        .save(widget.session, _active);
    if (!mounted) return;
    final active = _active();
    setState(() {
      _saving = false;
      _result = active ? result : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = switch (_result) {
      ExportResult.saved => 'Dosyan kaydedildi.',
      ExportResult.failed =>
        'Dosyan kaydedilemedi. Bağlantını ve kayıt konumunu kontrol et.',
      ExportResult.busy =>
        'Bir indirme işlemi sürüyor. Biraz bekleyip tekrar dene.',
      ExportResult.changed => 'İşlem durdu. Hesabını kontrol edip tekrar dene.',
      ExportResult.cancelled || null => null,
    };
    final retry = message != null && _result != ExportResult.saved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        if (message != null)
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: retry ? context.colors.error : context.colors.success,
              ),
            ),
          ),
        PulseButton(
          label: _saving
              ? 'Dosyan hazırlanıyor…'
              : retry
              ? 'Tekrar dene'
              : 'Dosyayı kaydet',
          isLoading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}

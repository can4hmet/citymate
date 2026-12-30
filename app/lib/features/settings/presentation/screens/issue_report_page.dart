import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/data/issue_report.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_entrance.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

extension on IssueTopic {
  Widget get badge {
    final (icon, tint) = switch (this) {
      IssueTopic.map => (AppIcons.exploreCity, AppColors.settingsGreen),
      IssueTopic.account => (AppIcons.shield, AppColors.settingsBlue),
      IssueTopic.notifications => (
        AppIcons.notification,
        AppColors.settingsCoral,
      ),
      IssueTopic.payment => (AppIcons.payment, AppColors.settingsPurple),
      IssueTopic.other => (AppIcons.help, AppColors.settingsOrange),
    };
    return SettingsCategoryIcon(icon: icon, tint: tint);
  }
}

class IssueReportPage extends ConsumerWidget {
  const IssueReportPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    // The editor, retry key and receipt belong to this session only.
    return _ReportForm(key: ObjectKey(session.sessionKey), session: session);
  }
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.session, super.key});
  final AuthState session;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  final _text = TextEditingController();
  IssueTopic _topic = IssueTopic.other;
  IssueReport? _attempt;
  ReportFailure? _failure;
  String? _validation;
  String? _receipt;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  // Reject oversized clipboard payloads before normalization or layout.
  // Each Unicode scalar can occupy two UTF-16 code units.
  TextEditingValue _limitPaste(TextEditingValue before, TextEditingValue next) {
    if (next.text.length <= IssueReport.maxLength * 2) return next;
    setState(() {
      _failure = null;
      _validation =
          'Metin çok uzun olduğu için eklenmedi. En fazla ${IssueReport.maxLength} karakter yazabilirsin.';
    });
    return before;
  }

  Future<void> _choose() async {
    FocusScope.of(context).unfocus();
    final choice = await showAppBottomSheet<IssueTopic>(
      context: context,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.space2),
        child: SettingsGroup(
          title: 'Konu',
          children: [
            for (final topic in IssueTopic.values)
              SettingsRow(
                label: topic.label,
                leading: MediaQuery.textScalerOf(context).scale(16) <= 24
                    ? topic.badge
                    : null,
                selected: topic == _topic,
                onTap: () => Navigator.pop(context, topic),
              ),
          ],
        ),
      ),
    );
    if (mounted && choice != null && choice != _topic) {
      setState(() {
        _topic = choice;
        _failure = null;
      });
    }
  }

  Future<void> _discard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Taslak silinsin mi?'),
        content: const Text('Çıkarsan yazdıkların kaybolur.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yazmaya devam et'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Taslağı sil'),
          ),
        ],
      ),
    );
    if (mounted && (discard ?? false)) Navigator.pop(context);
  }

  Future<void> _send() async {
    if (_sending || _receipt != null) return;
    final value = _text.text;
    final error = IssueReport.validate(value);
    if (error != null) {
      setState(() => _validation = error);
      return;
    }
    FocusScope.of(context).unfocus();
    final session = ref.read(authControllerProvider);
    if (!identical(session.sessionKey, widget.session.sessionKey)) return;

    // A lost response may mean a successful write. Retry the same request
    // until a different topic or description is actually submitted.
    final previous = _attempt;
    final report =
        previous != null &&
            previous.topic == _topic &&
            previous.description == IssueReport.normalize(value)
        ? previous
        : IssueReport(topic: _topic, description: value);
    setState(() {
      _attempt = report;
      _sending = true;
      _failure = null;
      _validation = null;
    });
    try {
      final receipt = await ref
          .read(issueReporterProvider)
          .submit(session, report);
      if (!mounted) return;
      if (ModalRoute.isCurrentOf(context) ?? false) {
        HapticFeedback.mediumImpact().ignore();
      }
      _receipt = receipt;
      _attempt = null;
      _text.clear();
    } on ReportFailure catch (failure) {
      _failure = failure;
      if (failure == ReportFailure.conflict) _attempt = null;
    } on Object {
      _failure = ReportFailure.unavailable;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _copy(String receipt) async {
    var message = 'Bildirim numarası kopyalandı.';
    try {
      await Clipboard.setData(ClipboardData(text: receipt));
    } on PlatformException {
      message = 'Numara kopyalanamadı.';
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = widget.session;
    final length = IssueReport.normalize(_text.text).runes.length;
    final draft = length > 0;
    final message =
        _validation ??
        switch (_failure) {
          ReportFailure.offline =>
            'Bağlantını kontrol et. Yazdıkların bu ekranda duruyor.',
          ReportFailure.limited =>
            'Bildirim sınırına ulaşıldı. Bir süre sonra tekrar dene veya '
                'destek@citymate.app adresine yaz.',
          ReportFailure.invalid => 'Açıklamanı kontrol edip tekrar dene.',
          ReportFailure.session =>
            'Oturumun doğrulanamadı. Giriş durumunu kontrol et.',
          ReportFailure.conflict => 'Bildirim kaydedilemedi. Tekrar dene.',
          ReportFailure.unavailable =>
            'Bildirimin alındığını doğrulayamadık. Tekrar dene.',
          null => null,
        };
    return PopScope<void>(
      canPop: !draft && !_sending,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && draft && !_sending) await _discard();
      },
      child: SettingsPage(
        title: 'Sorun bildir',
        emblem: const SettingsCategoryIcon(
          icon: AppIcons.report,
          tint: AppColors.settingsOrange,
        ),
        children: [
          if (_receipt case final receipt?)
            SettingsEntrance(
              child: Column(
                spacing: AppSpacing.space2,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: SettingsGroup(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.space3),
                          child: Column(
                            spacing: AppSpacing.space1,
                            children: [
                              Icon(
                                AppIcons.fieldValid,
                                size: 44,
                                color: colors.success,
                              ),
                              Text(
                                'Bildirimin alındı',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.heading.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                              Text(
                                'Desteğe ulaşırken bu numarayı kullanabilirsin.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SettingsRow(
                          label: receipt,
                          subtitle: 'Numarayı kopyala',
                          icon: AppIcons.copy,
                          onTap: () => _copy(receipt),
                        ),
                      ],
                    ),
                  ),
                  PulseButton(
                    label: 'Tamam',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            )
          else ...[
            SettingsGroup(
              footnote:
                  '${session.isAuthenticated ? 'Bildirimin hesabına bağlanır.' : 'Misafir olarak gönderiyorsun.'} Şifre, doğrulama kodu veya kişisel bilgi paylaşma.',
              children: [
                SettingsRow(
                  label: 'Konu',
                  value: _topic.label,
                  onTap: _sending ? null : _choose,
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.space2),
                  child: Column(
                    spacing: AppSpacing.space1,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.space1,
                        children: [
                          ExcludeSemantics(
                            child: Text(
                              'Ne oldu?',
                              style: AppTextStyles.body
                                  .weighted(FontWeight.w600)
                                  .copyWith(color: colors.textPrimary),
                            ),
                          ),
                          Text(
                            '$length / ${IssueReport.maxLength}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: length > IssueReport.maxLength
                                  ? colors.error
                                  : colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Semantics(
                        label: 'Ne oldu?',
                        child: TextField(
                          controller: _text,
                          inputFormatters: [
                            TextInputFormatter.withFunction(_limitPaste),
                          ],
                          enabled: !_sending,
                          minLines: 4,
                          maxLines: 8,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          autocorrect: false,
                          enableSuggestions: false,
                          style: AppTextStyles.body.copyWith(
                            color: colors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Hangi adımda neyle karşılaştın?',
                            hintMaxLines: 5,
                            hintStyle: AppTextStyles.body.copyWith(
                              color: colors.textTertiary,
                            ),
                          ),
                          onChanged: (_) => setState(() {
                            _failure = null;
                            _validation = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: AppTextStyles.bodySmall.copyWith(color: colors.error),
                ),
              ),
            PulseButton(
              label: _sending
                  ? 'Gönderiliyor…'
                  : _failure == null
                  ? 'Gönder'
                  : 'Tekrar dene',
              isLoading: _sending,
              onPressed: _sending ? null : _send,
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/application/notification_controller.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/data/quiet_hours.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class QuietHoursRow extends ConsumerWidget {
  const QuietHoursRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    final settings = canManageNotices(session)
        ? ref.watch(notificationControllerProvider).asData?.value
        : null;
    return SettingsRow(
      label: 'Sessiz saatler',
      value: switch (settings) {
        NoticeSettings(quietHoursUnconfirmed: true) => 'Doğrulanamadı',
        NoticeSettings(quietHours: QuietHours(enabled: false)) => 'Kapalı',
        NoticeSettings(quietHours: final hours?) =>
          '${hours.startLabel}–${hours.endLabel}',
        _ => null,
      },
      onTap: () async {
        if (ModalRoute.isCurrentOf(context) != true) return;
        await openSettingsPage(context, _QuietHoursPage(session.sessionKey));
      },
    );
  }
}

class _QuietHoursPage extends ConsumerStatefulWidget {
  const _QuietHoursPage(this.sessionKey);
  final Object sessionKey;

  @override
  ConsumerState<_QuietHoursPage> createState() => _QuietHoursPageState();
}

class _QuietHoursPageState extends ConsumerState<_QuietHoursPage> {
  QuietHours? _draft;
  NoticeChange? _result;
  bool _saving = false;

  bool _owns(AuthState state) =>
      identical(state.sessionKey, widget.sessionKey) && canManageNotices(state);

  bool get _active =>
      mounted &&
      (ModalRoute.isCurrentOf(context) ?? false) &&
      _owns(ref.read(authControllerProvider));

  void _edit(QuietHours value) {
    if (_saving || !_active) return;
    setState(() {
      _draft = value;
      _result = null;
    });
  }

  Future<void> _pick(QuietHours hours, {required bool start}) async {
    if (_saving || !_active) return;
    final minutes = start ? hours.startMinute : hours.endMinute;
    final time = await showTimePicker(
      context: context,
      useRootNavigator: false,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      helpText: start ? 'Başlangıç saati' : 'Bitiş saati',
      cancelText: 'Vazgeç',
      confirmText: 'Tamam',
      builder: (context, child) => Consumer(
        builder: (context, ref, _) {
          if (!mounted || !_owns(ref.watch(authControllerProvider))) {
            final dialog = ModalRoute.of(context)!;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (dialog.isActive) dialog.navigator?.removeRoute(dialog);
            });
            return const SizedBox.shrink();
          }
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      ),
    );
    if (time == null || !_active) return;
    final value = time.hour * 60 + time.minute;
    _edit(
      start
          ? hours.copyWith(startMinute: value)
          : hours.copyWith(endMinute: value),
    );
  }

  Future<void> _save(QuietHours hours) async {
    if (_saving || !_active) return;
    setState(() {
      _saving = true;
      _result = null;
    });
    final result = await ref
        .read(notificationControllerProvider.notifier)
        .saveQuietHours(widget.sessionKey, hours);
    if (!mounted) return;
    final active = _active;
    setState(() {
      _saving = false;
      if (active) {
        _result = result;
        if (result == NoticeChange.saved) _draft = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider);
    return SettingsPage(
      title: 'Sessiz saatler',
      emblem: const SettingsCategoryIcon(
        icon: AppIcons.moonStar,
        tint: AppColors.settingsIndigo,
      ),
      children: [
        if (session is AuthGuest)
          SettingsGroup(
            children: [
              SettingsRow(
                label: 'Giriş yapın',
                subtitle: 'Sessiz saatlerini hesabında sakla.',
                onTap: () => openSignIn(context),
              ),
            ],
          )
        else if (!_owns(session))
          const SettingsGroup(
            children: [
              SettingsRow(
                label: 'Oturum değişti. Bildirimler ekranına geri dön.',
              ),
            ],
          )
        else
          ...ref
              .watch(notificationControllerProvider)
              .when(
                skipLoadingOnRefresh: false,
                data: (settings) => settings.quietHours == null
                    ? _retry('Sessiz saatler henüz kullanılamıyor.')
                    : _editor(
                        settings.quietHours!,
                        unconfirmed: settings.quietHoursUnconfirmed,
                        busy: settings.saving || _saving,
                      ),
                loading: () => const [
                  SettingsGroup(
                    children: [SettingsRow(label: 'Tercihler yükleniyor…')],
                  ),
                ],
                error: (_, _) => _retry('Sessiz saatler alınamadı.'),
              ),
      ],
    );
  }

  List<Widget> _retry(String message) => [
    SettingsGroup(
      children: [
        SettingsRow(
          label: 'Tekrar dene',
          subtitle: message,
          onTap: () => ref.invalidate(notificationControllerProvider),
        ),
      ],
    ),
  ];

  List<Widget> _editor(
    QuietHours saved, {
    required bool busy,
    required bool unconfirmed,
  }) {
    final hours = _draft ?? saved;
    // Turning off never persists hidden edits, including equal start and end.
    final next = hours.enabled ? hours : saved.copyWith(enabled: false);
    final colors = context.colors;
    final status = !next.valid
        ? 'Başlangıç ve bitiş saati aynı olamaz.'
        : switch (unconfirmed && !busy ? NoticeChange.failed : _result) {
            NoticeChange.saved => 'Sessiz saatler kaydedildi.',
            NoticeChange.failed => 'Kaydı doğrulayamadık. Tekrar dene.',
            NoticeChange.denied => 'Bu saat aralığı kullanılamıyor.',
            NoticeChange.busy => 'İşlem sürüyor. Biraz bekle.',
            NoticeChange.changed || null => null,
          };
    return [
      SettingsGroup(
        footnote:
            'Bildirim almak istemediğin saatleri seç. Test bildirimi bu tercihten etkilenmez.',
        children: [
          SwitchListTile(
            value: hours.enabled,
            onChanged: busy
                ? null
                : (value) => _edit(hours.copyWith(enabled: value)),
            activeTrackColor: colors.brand,
            activeThumbColor: colors.onBrand,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space2,
            ),
            title: Text(
              'Sessiz saatleri kullan',
              style: AppTextStyles.body
                  .weighted(FontWeight.w600)
                  .copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
      if (hours.enabled) ...[
        SettingsGroup(
          title: 'Her gün',
          footnote: hours.crossesMidnight
              ? 'Sessiz saatler ertesi gün sona erer.'
              : null,
          children: [
            _TimeRow(
              label: 'Başlangıç',
              time: hours.startLabel,
              minutes: hours.startMinute,
              onTap: busy ? null : () => _pick(hours, start: true),
            ),
            _TimeRow(
              label: 'Bitiş',
              time: hours.endLabel,
              minutes: hours.endMinute,
              onTap: busy ? null : () => _pick(hours, start: false),
            ),
          ],
        ),
        _zones(saved, hours, busy: busy),
      ],
      if (status != null)
        Semantics(
          liveRegion: true,
          child: Text(
            status,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: _result == NoticeChange.saved
                  ? colors.success
                  : colors.error,
            ),
          ),
        ),
      PulseButton(
        label: 'Kaydet',
        isLoading: _saving,
        onPressed: busy || !next.valid || (!unconfirmed && next == saved)
            ? null
            : () => _save(next),
      ),
    ];
  }

  Widget _zones(QuietHours saved, QuietHours hours, {required bool busy}) {
    final device = ref.watch(deviceTimeZoneProvider).asData?.value;
    final zones = <String>{
      QuietHours.turkey,
      ?device,
      saved.timeZone,
      hours.timeZone,
    };
    return SettingsGroup(
      title: 'Saat dilimi',
      children: [
        for (final zone in zones)
          SettingsRow(
            label: zone == QuietHours.turkey
                ? 'Türkiye'
                : zone.split('/').last.replaceAll('_', ' '),
            subtitle: zones.length > 1 && zone == device ? 'Bu cihaz' : null,
            selected: zone == hours.timeZone,
            onTap: busy || zones.length == 1
                ? null
                : () => _edit(hours.copyWith(timeZone: zone)),
          ),
      ],
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.time,
    required this.minutes,
    required this.onTap,
  });

  final String label;
  final String time;
  final int minutes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final night = minutes < 6 * 60 || minutes >= 18 * 60;
    final tint = night ? AppColors.settingsIndigo : AppColors.settingsOrange;
    final ink = context.colors.textPrimary;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space2),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.space1,
                runSpacing: AppSpacing.half,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: tint.withValues(alpha: .13),
                        child: Icon(
                          night ? AppIcons.moonStar : AppIcons.themeLight,
                          color: tint,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.space1),
                      Flexible(
                        child: Text(
                          label,
                          style: AppTextStyles.body
                              .weighted(FontWeight.w600)
                              .copyWith(color: ink),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    time,
                    style: AppTextStyles.body
                        .weighted(FontWeight.w800)
                        .copyWith(color: ink, fontSize: 26, height: 1.2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

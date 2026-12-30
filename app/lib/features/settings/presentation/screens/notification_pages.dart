import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/presentation/widgets/marketing_consent_row.dart';
import 'package:citymate/features/premium/application/premium_access_provider.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:citymate/features/settings/application/notification_controller.dart';
import 'package:citymate/features/settings/data/notification_device.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/screens/quiet_hours_page.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

extension on NoticeTopic {
  String get label => switch (this) {
    NoticeTopic.appointment => 'Randevu hatırlatmaları',
    NoticeTopic.business => 'İşletme duyuruları',
    NoticeTopic.reply => 'Yorum yanıtları',
    NoticeTopic.pharmacy => 'Nöbetçi eczane uyarıları',
    NoticeTopic.price => 'Fiyat ve menü takibi',
  };

  String summary(NoticeSettings settings) {
    if (this == NoticeTopic.price && !settings.premium) return 'Premium';
    final channels = [
      if (settings.isOn(this, NoticeChannel.push)) 'Anlık',
      if (settings.isOn(this, NoticeChannel.email)) 'E-posta',
      if (settings.isOn(this, NoticeChannel.sms)) 'SMS',
    ];
    return channels.isEmpty ? 'Kapalı' : channels.join(' · ');
  }
}

List<Widget> notificationSections(BuildContext context, WidgetRef ref) {
  final session = ref.watch(authControllerProvider);
  final key = session.sessionKey;
  return [
    const _DeviceTest(),
    if (canManageNotices(session))
      _preferences(
        ref,
        'Bildirim türleri',
        (settings) => SettingsGroup(
          title: 'Bildirim türleri',
          footnote:
              'Tercihlerin hesabına kaydedilir. Bu bildirimler henüz gönderilmiyor.',
          children: [
            for (final topic in NoticeTopic.values)
              SettingsRow(
                label: topic.label,
                value: topic.summary(settings),
                onTap: () => openNotificationChannels(context, topic, key),
              ),
          ],
        ),
      ),
    const SettingsGroup(children: [QuietHoursRow()]),
    if (canManageNotices(session))
      SettingsGroup(
        title: 'İletişim tercihleri',
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space2,
              vertical: AppSpacing.half,
            ),
            child: MarketingConsentRow(key: ObjectKey(key)),
          ),
        ],
      )
    else
      SettingsGroup(
        children: [
          if (session is AuthGuest)
            SettingsRow(
              label: 'Giriş yapın',
              subtitle: 'Bildirim ve iletişim tercihlerini yönet.',
              onTap: () => openSignIn(context),
            )
          else
            const SettingsRow(label: 'Hesap doğrulaması gerekli'),
        ],
      ),
  ];
}

class _DeviceTest extends ConsumerStatefulWidget {
  const _DeviceTest();

  @override
  ConsumerState<_DeviceTest> createState() => _DeviceTestState();
}

class _DeviceTestState extends ConsumerState<_DeviceTest> {
  bool _busy = false;
  bool _settingsFailed = false;
  TestNotice? _result;

  bool get _blocked =>
      _result == TestNotice.blocked || _result == TestNotice.channelBlocked;

  Future<void> _run() async {
    if (_busy || ModalRoute.isCurrentOf(context) != true) return;
    setState(() => _busy = true);
    final device = ref.read(notificationDeviceProvider);
    if (_blocked) {
      _settingsFailed = !await device.openSettings(
        channel: _result == TestNotice.channelBlocked,
      );
      _result = null;
    } else {
      _settingsFailed = false;
      _result = await device.sendTest();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final message = switch (_result) {
      TestNotice.accepted =>
        'Cihazın testi kabul etti. Bildirimin görünmesi cihaz ayarlarına bağlı.',
      TestNotice.quiet =>
        'Cihazın testi sessiz olarak kabul etti. Bildirim merkezini kontrol et.',
      TestNotice.blocked =>
        'CityMate bildirimlerine cihaz ayarlarından izin ver.',
      TestNotice.channelBlocked => 'Cihaz ayarlarında test bildirimlerini aç.',
      TestNotice.failed => 'Test bildirimi gönderilemedi. Tekrar dene.',
      TestNotice.busy => 'Bir test sürüyor. Biraz bekleyip tekrar dene.',
      null when _settingsFailed =>
        'Ayarlar açılamadı. Telefonunun bildirim ayarlarını kontrol et.',
      null => 'Bu test yalnızca bu cihazda çalışır.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space1,
      children: [
        PulseButton(
          label: _blocked ? 'Cihaz ayarlarını aç' : 'Test bildirimi gönder',
          isLoading: _busy,
          onPressed: _busy ? null : _run,
        ),
        _Message(
          message,
          error: _result == TestNotice.failed || _settingsFailed,
        ),
      ],
    );
  }
}

Widget _preferences(
  WidgetRef ref,
  String title,
  Widget Function(NoticeSettings) content,
) => ref
    .watch(notificationControllerProvider)
    .when(
      skipLoadingOnRefresh: false,
      data: content,
      loading: () => SettingsGroup(
        title: title,
        children: const [SettingsRow(label: 'Tercihler yükleniyor…')],
      ),
      error: (_, _) => SettingsGroup(
        title: title,
        children: [
          SettingsRow(
            label: 'Tekrar dene',
            subtitle: 'Bildirim tercihleri alınamadı.',
            onTap: () => ref.invalidate(notificationControllerProvider),
          ),
        ],
      ),
    );

Future<void> openNotificationChannels(
  BuildContext context,
  NoticeTopic topic,
  Object sessionKey,
) async {
  if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
  await openSettingsPage(
    context,
    _ChannelsPage(topic: topic, sessionKey: sessionKey),
  );
}

class _ChannelsPage extends ConsumerStatefulWidget {
  const _ChannelsPage({required this.topic, required this.sessionKey});

  final NoticeTopic topic;
  final Object sessionKey;

  @override
  ConsumerState<_ChannelsPage> createState() => _ChannelsPageState();
}

class _ChannelsPageState extends ConsumerState<_ChannelsPage> {
  NoticeChange? _result;

  bool _current(AuthState session) =>
      canManageNotices(session) &&
      identical(session.sessionKey, widget.sessionKey);

  Future<void> _change(NoticeChannel channel, {required bool enabled}) async {
    if (!mounted ||
        ModalRoute.isCurrentOf(context) != true ||
        !_current(ref.read(authControllerProvider))) {
      return;
    }
    final result = await ref
        .read(notificationControllerProvider.notifier)
        .change(widget.sessionKey, widget.topic, channel, enabled: enabled);
    if (mounted && _current(ref.read(authControllerProvider))) {
      setState(() => _result = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _current(ref.watch(authControllerProvider));
    if (current && widget.topic == NoticeTopic.price) {
      // The membership card may be offstage or absent when the user comes
      // from Notifications. Keep its transition and resume checks alive.
      ref.listen(premiumAccessProvider, (previous, next) {
        if (!_current(ref.read(authControllerProvider))) return;
        final settings = ref.read(notificationControllerProvider).asData?.value;
        final status = next.asData?.value.status;
        if (next.isLoading ||
            (status != null &&
                settings != null &&
                settings.premium != (status == PremiumStatus.active))) {
          _result = null;
          ref.invalidate(notificationControllerProvider);
        }
      });
    }
    return SettingsPage(
      title: widget.topic.label,
      children: [
        if (!current)
          const _Message('Oturum değişti. Geri dönüp tekrar aç.')
        else
          _preferences(ref, 'Bildirim kanalları', _channels),
      ],
    );
  }

  Widget _channels(NoticeSettings settings) {
    final topic = widget.topic;
    final premiumOnly = topic == NoticeTopic.price && !settings.premium;
    final colors = context.colors;
    final status = settings.saving
        ? 'Kaydediliyor…'
        : switch (_result) {
            NoticeChange.saved => 'Tercihin kaydedildi.',
            NoticeChange.failed =>
              'Kaydı doğrulayamadık. Güncel tercihini kontrol et.',
            NoticeChange.denied => 'Bu kanal şu anda kullanılamıyor.',
            NoticeChange.busy => 'İşlem sürüyor. Biraz bekle.',
            NoticeChange.changed || null => null,
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        SettingsGroup(
          title: 'Bildirim kanalları',
          footnote: premiumOnly
              ? 'Fiyat ve menü takibi için Premium üyelik gerekir.'
              : null,
          children: [
            for (final channel in NoticeChannel.values)
              SwitchListTile(
                value: settings.isOn(topic, channel),
                onChanged:
                    settings.saving || !settings.available(topic, channel)
                    ? null
                    : (value) => _change(channel, enabled: value),
                activeTrackColor: colors.brand,
                activeThumbColor: colors.onBrand,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                title: Text(
                  switch (channel) {
                    NoticeChannel.push => 'Anlık bildirim',
                    NoticeChannel.email => 'E-posta',
                    NoticeChannel.sms => 'SMS',
                  },
                  style: AppTextStyles.body
                      .weighted(FontWeight.w600)
                      .copyWith(color: colors.textPrimary),
                ),
                subtitle: premiumOnly || settings.available(topic, channel)
                    ? null
                    : Text(
                        channel == NoticeChannel.email
                            ? 'Doğrulanmış e-posta adresi gerekir.'
                            : 'Doğrulanmış telefon numarası gerekir.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
              ),
          ],
        ),
        if (status != null)
          _Message(
            status,
            error: !settings.saving && _result != NoticeChange.saved,
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {this.error = false});

  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: AppTextStyles.bodySmall.copyWith(
        color: error ? context.colors.error : context.colors.textSecondary,
      ),
    ),
  );
}

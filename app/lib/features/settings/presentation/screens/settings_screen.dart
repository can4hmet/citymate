import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/marketing_consent_row.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/theme_choice.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Settings — and the account is one of its headings, not a screen of its
/// own.
///
/// **This replaces "Hesabım".** Two pages, one called account and one called
/// settings, are the same thing under two names: nobody can predict which of
/// them holds "tema" or "hesabımı sil", so they open both. §4 describes a
/// single tree with the account at the top of it, and this is that tree.
///
/// **Every heading in §4 is here from the first release, and the ones whose
/// feature has not shipped say so.** The alternative — hiding a heading
/// until its feature lands — makes the settings screen change shape every
/// release and hides the product's own map from the person using it. A row
/// marked *yakında* is not a dead control (§1.6 forbids those): it opens a
/// sheet saying exactly what it will do and what it is waiting on.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final user = ref.watch(authControllerProvider).user;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The header is the brand gradient in both themes, so the glyphs over
      // it are light in both themes.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: colors.background,
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            _Header(user: user),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space2,
                AppSpacing.space3,
                AppSpacing.space2,
                AppSpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (user == null)
                    const _GuestGroup()
                  else
                    _AccountGroup(user: user),
                  const _Gap(),
                  const _PrivacyGroup(),
                  const _Gap(),
                  _NotificationsGroup(key: ValueKey(user?.id)),
                  const _Gap(),
                  const _AppearanceGroup(),
                  const _Gap(),
                  const _LocationGroup(),
                  const _Gap(),
                  const _StorageGroup(),
                  const _Gap(),
                  const _SubscriptionGroup(),
                  const _Gap(),
                  const _LanguageGroup(),
                  const _Gap(),
                  const _AccessibilityGroup(),
                  const _Gap(),
                  const _SupportGroup(),
                  const _Gap(),
                  const _LegalGroup(),
                  const SizedBox(height: AppSpacing.space4),
                  _SignOutRow(),
                  const SizedBox(height: AppSpacing.space2),
                  // **Last, quiet, and never a filled button.** §1.11
                  // requires the option to exist and to work; §12 makes it a
                  // right rather than a courtesy. Neither asks for it to be
                  // easy to hit by mistake, and a destructive action sitting
                  // under the one people press every day would be.
                  Center(
                    child: TextButton(
                      onPressed: () => _confirmDeletion(context, ref),
                      child: Text(
                        'Hesabımı sil',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space2),
                  Center(
                    child: Text(
                      'CityMate $appVersion',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textTertiary.withValues(
                          alpha: isDark ? 0.8 : 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The version shown at the foot of the screen.
///
/// A constant rather than a package: reading it at run time means an extra
/// dependency and a platform channel for a string that changes once a
/// release, and §1.4 asks what every dependency buys before it goes in. It
/// mirrors `pubspec.yaml`; the release script is where the two are kept in
/// step.
const String appVersion = '0.1.0';

class _Gap extends StatelessWidget {
  const _Gap();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: AppSpacing.space3);
}

/// The brand block at the top: who is signed in, and a way back.
///
/// The one place on this screen that carries the gradient (§10 allows one),
/// and the reason the account does not need a card of its own further down.
class _Header extends StatelessWidget {
  const _Header({required this.user});

  /// Null for a guest. The header still draws — this screen is mostly about
  /// the device, and a visitor is entitled to all of it.
  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final still = context.reducedMotion;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadii.sheet),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.vertical),
        child: Stack(
          children: [
            // A grain over flat brand colour: §1.2 counts a perfectly even
            // fill among the tells of generated work, and this is the
            // largest flat surface in the app.
            const Positioned.fill(
              child: IgnorePointer(child: GrainOverlay(opacity: 0.06)),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.space2,
                top + AppSpacing.space1,
                AppSpacing.space2,
                AppSpacing.space3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _GlassButton(
                        icon: AppIcons.back,
                        label: 'Geri',
                        onTap: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.home),
                      ),
                      const SizedBox(width: AppSpacing.space1 + 4),
                      Flexible(
                        child: Text(
                          'Ayarlar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.heading.copyWith(
                            color: AppColors.onBrand,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.space3),
                  if (user case final signedIn?)
                    Row(
                      children: [
                        _Avatar(user: signedIn, still: still),
                        const SizedBox(width: AppSpacing.space2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                signedIn.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.headingLarge.copyWith(
                                  color: AppColors.onBrand,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                signedIn.email ?? '—',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.onBrand.withValues(
                                    alpha: 0.78,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.space1),
                              _AccountChip(type: signedIn.accountType),
                            ],
                          ),
                        ),
                      ],
                    )
                  else
                    const _GuestIdentity(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Who the header says you are when nobody has said.
///
/// Not an empty avatar and a blank name. "Misafir" is a real answer, and
/// the line under it says the one thing an account buys that a guest can
/// feel the absence of — that what you write and save follows you.
class _GuestIdentity extends StatelessWidget {
  const _GuestIdentity();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.onBrand.withValues(alpha: 0.16),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.onBrand.withValues(alpha: 0.42),
              width: 1.4,
            ),
          ),
          child: const Icon(AppIcons.guest, size: 26, color: AppColors.onBrand),
        ),
        const SizedBox(width: AppSpacing.space2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Misafir',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingLarge.copyWith(
                  color: AppColors.onBrand,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Yorumlarınız ve favorileriniz bu cihazda kalır',
                maxLines: 2,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.onBrand.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What stands where the account group would be, for a visitor.
///
/// **An invitation, not a locked door.** Every row in the real account
/// group is about something that only exists once there is an account, so
/// showing them greyed out would be eight dead controls (§1.6). One row
/// that says what an account is for, and takes you there, is the whole
/// group's content for somebody who has not got one.
class _GuestGroup extends StatelessWidget {
  const _GuestGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Hesap',
      icon: AppIcons.person,
      children: [
        SettingsRow(
          icon: AppIcons.person,
          label: 'Giriş yapın',
          subtitle:
              'Yorumlarınız, favorileriniz ve randevularınız sizinle '
              'taşınsın',
          onTap: () => context.push(
            AppRoutes.signInPathReturningTo(AppRoutes.settings),
          ),
        ),
        SettingsRow(
          icon: AppIcons.business,
          label: 'İşletme hesabı başvurusu',
          subtitle: 'İşletmenizi CityMate üzerinde yönetin',
          onTap: () => _showBusinessApplication(context),
        ),
      ],
    );
  }
}

/// The initial, in a ring. No photograph until there is one to show — an
/// empty grey circle with a person glyph in it says "we have nothing" in a
/// place where the name already says everything.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.user, required this.still});

  final AppUser user;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final initial = user.displayName.trim().isEmpty
        ? '?'
        : user.displayName.trim().characters.first.toUpperCase();

    return Container(
      width: 58,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.onBrand.withValues(alpha: 0.16),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.onBrand.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Text(
        initial,
        style: AppTextStyles.displayLarge.copyWith(
          color: AppColors.onBrand,
          fontSize: 24,
        ),
      ),
    );
  }
}

class _AccountChip extends StatelessWidget {
  const _AccountChip({required this.type});

  final AccountType type;

  @override
  Widget build(BuildContext context) {
    final business = type == AccountType.business;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.onBrand.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            business ? AppIcons.business : AppIcons.person,
            size: 12,
            color: AppColors.onBrand,
          ),
          const SizedBox(width: 5),
          // Flexible: at 1.3x text on a 320pt phone "İşletme hesabı" is
          // wider than the space left beside a 58pt avatar.
          Flexible(
            child: Text(
              business ? 'İşletme hesabı' : 'Kişisel hesap',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.onBrand,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.onBrand.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(AppRadii.control - 2),
            border: Border.all(
              color: AppColors.onBrand.withValues(alpha: 0.28),
            ),
          ),
          child: Icon(icon, size: 19, color: AppColors.onBrand),
        ),
      ),
    );
  }
}

// ── The groups ─────────────────────────────────────────────────────────────

class _AccountGroup extends ConsumerWidget {
  const _AccountGroup({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingsGroup(
      title: 'Hesap',
      icon: AppIcons.person,
      children: [
        SettingsRow(
          icon: AppIcons.edit,
          label: 'Profil bilgileri',
          subtitle: 'Ad, avatar, e-posta ve telefon',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Profil bilgileri',
            body:
                'Adınızı, avatarınızı, e-postanızı ve telefonunuzu buradan '
                'düzenleyeceksiniz. E-posta ve telefon değişikliği yeni '
                'adrese doğrulama kodu gönderilerek tamamlanacak — bu yüzden '
                'doğrulama akışının ikinci turuyla birlikte açılıyor.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.password,
          label: 'Şifre değiştir',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Şifre değiştir',
            body:
                'Mevcut şifrenizi doğrulayıp yenisini belirleyeceğiniz akış. '
                'Şifrenizi şu an unuttuysanız giriş ekranındaki "Şifremi '
                'unuttum" bağlantısı sonuna kadar çalışıyor.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.mail,
          label: 'Bağlı hesaplar',
          subtitle: 'Google, Apple',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Bağlı hesaplar',
            body:
                'Google ile giriş çalışıyor; Apple ile giriş, ücretli Apple '
                'geliştirici hesabı açıldığında etkinleşecek. Bu ekran, aynı '
                'e-postaya sahip hesapların birleştirilmesini de burada '
                'yönetecek.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.devices,
          label: 'Oturum açık cihazlar',
          subtitle: 'Nerede giriş yapıldığını görün, uzaktan çıkış yapın',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Oturum açık cihazlar',
            body:
                'Hesabınıza giriş yapılmış cihazların listesi ve tek tek ya '
                'da topluca çıkış yapma. Sunucu tarafında oturum kaydının '
                'tutulmasını gerektiriyor; güvenlik turuyla birlikte geliyor.',
          ),
        ),
        if (user.accountType == AccountType.user)
          SettingsRow(
            icon: AppIcons.business,
            label: 'İşletme hesabı başvurusu',
            subtitle: 'İşletmenizi CityMate üzerinde yönetin',
            onTap: () => _showBusinessApplication(context),
          ),
      ],
    );
  }
}

class _PrivacyGroup extends StatelessWidget {
  const _PrivacyGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Gizlilik ve güvenlik',
      icon: AppIcons.privacy,
      children: [
        SettingsRow(
          icon: AppIcons.shield,
          label: 'İki adımlı doğrulama',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'İki adımlı doğrulama',
            body:
                'Girişte şifrenin yanında ikinci bir adım. Yanında hesap '
                'kurtarma da geliyor: doğrulama aracınıza erişimi '
                'kaybettiğinizde hesabınıza dönebilmeniz gerekiyor, ve o '
                'süreç olmadan iki adımlı doğrulamayı açmak insanları '
                'hesaplarının dışında bırakır.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.appLock,
          label: 'Uygulama kilidi',
          subtitle: 'Biyometrik veya PIN',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Uygulama kilidi',
            body:
                'Uygulamayı her açışta parmak izi, yüz tanıma ya da PIN '
                'sorulması. Cihaz güvenli alanı üzerinden çalışacak.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.location,
          label: 'Konum tercihleri',
          subtitle: 'Konumun ne için kullanıldığı ve geçmişi temizleme',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Konum tercihleri',
            body:
                'Konum yalnızca size yakın olanları göstermek için '
                'kullanılacak ve izni siz vereceksiniz. Ayrıntılı tercihler '
                've konum geçmişini temizleme, konum tabanlı özellikler '
                '(nöbetçi eczane, yakınımdaki duraklar) açıldığında burada '
                'olacak.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.person,
          label: 'Engellenen kullanıcılar ve işletmeler',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Engellenenler',
            body:
                'Yorumlarını görmek istemediğiniz kullanıcılar ve '
                'işletmeler. Yorum sistemi açıldığında birlikte geliyor.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.storage,
          label: 'Verilerimi indir',
          subtitle: 'KVKK kapsamındaki veri sahibi hakkınız',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Verilerimi indir',
            body:
                'Hesabınızda tuttuğumuz verilerin makine tarafından '
                'okunabilir bir kopyası. Talebinizi bugün '
                'destek@citymate.app adresinden iletebilirsiniz; buradaki '
                'kendi kendine servis akışı hazırlanıyor.',
          ),
        ),
      ],
    );
  }
}

class _NotificationsGroup extends StatelessWidget {
  const _NotificationsGroup({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Bildirimler',
      icon: AppIcons.notification,
      footnote:
          'Randevu hatırlatmaları, işletme duyuruları, yorum yanıtları ve '
          'nöbetçi eczane uyarıları ücretsiz sürümde de açıktır. Pazarlama '
          'bildirimleri bunlardan bağımsızdır ve yalnızca açık rızanızla '
          'gönderilir.',
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.space2,
            vertical: AppSpacing.space1 + 2,
          ),
          // **Where the optional consent lives.** §12 requires it to be
          // collected separately from the mandatory ones and to be
          // withdrawable at any time; the sign-up form is the wrong place
          // for the first half of that and cannot do the second half at all.
          child: MarketingConsentRow(),
        ),
        SettingsRow(
          icon: AppIcons.notification,
          label: 'Bildirim türleri',
          subtitle: 'Randevu, duyuru, yorum yanıtı, nöbetçi eczane',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Bildirim türleri',
            body:
                'Her bildirim türü için ayrı anahtar ve kanal tercihi (anlık '
                'bildirim, e-posta, SMS). Bildirim altyapısı Sürüm 3 ile '
                'geliyor; bu ekran onunla birlikte dolacak.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.quietHours,
          label: 'Sessiz saatler',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Sessiz saatler',
            body:
                'Belirlediğiniz saat aralığında bildirim gelmemesi. '
                'Nöbetçi eczane uyarıları hayati olabileceği için bu '
                'aralığın dışında tutulacak.',
          ),
        ),
      ],
    );
  }
}

class _AppearanceGroup extends StatelessWidget {
  const _AppearanceGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Görünüm ve kişiselleştirme',
      icon: AppIcons.appearance,
      children: [
        const ThemeChoice(),
        SettingsRow(
          icon: AppIcons.palette,
          label: 'Harita teması',
          subtitle: 'Mürekkep Mavisi, Neon Mor, Petrol Yeşili',
          trailing: SettingsTrailing.premium,
          onTap: () => _soon(
            context,
            title: 'Harita temaları',
            body:
                'Varsayılan harita zaten uygulamanın temasıyla birlikte '
                'dönüyor. Mürekkep Mavisi, Neon Mor ve Petrol Yeşili '
                'Premium ile açılacak — bunlar açık/koyu tercihi değil, '
                'seçilmiş bir kimlik.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.viewMap,
          label: 'Varsayılan harita görünümü',
          value: 'Sokak',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Varsayılan harita görünümü',
            body:
                'Sokak ve Uydu arasında geçiş, ve hangisiyle açılacağının '
                'hatırlanması. Uydu görünümü şehir haritasıyla birlikte '
                'geliyor.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.typography,
          label: 'Yazı boyutu',
          subtitle: 'Şu an sistemin yazı boyutu kullanılıyor',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Yazı boyutu',
            body:
                'Uygulama şu an telefonunuzun yazı boyutu ayarına uyuyor ve '
                'ona göre test ediliyor. Uygulama içinden ayrı bir ölçek, '
                'sistem ayarının üstüne bir kademe daha isteyenler için '
                'gelecek.',
          ),
        ),
      ],
    );
  }
}

class _LocationGroup extends StatelessWidget {
  const _LocationGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Konum ve harita',
      icon: AppIcons.location,
      children: [
        SettingsRow(
          icon: AppIcons.exploreCity,
          label: 'Şehir seçimi',
          subtitle: 'Uygulamanın hangi şehri gösterdiğini değiştirin',
          onTap: () => context.go(AppRoutes.citySelect),
        ),
        SettingsRow(
          icon: AppIcons.location,
          label: 'Konum izni',
          subtitle: 'Sistem ayarlarından yönetilir',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Konum izni',
            body:
                'Konum izni telefonun sistem ayarlarından yönetilir; buradan '
                'doğrudan o ekrana gitme kısayolu, konumu kullanan ilk '
                'özellikle birlikte açılacak. İzin vermemek uygulamanın '
                'temel işlevini engellemez.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.transitRoute,
          label: 'Toplu taşıma katmanı',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Toplu taşıma katmanı',
            body:
                'Hatların ve durakların haritada varsayılan olarak açık mı '
                'kapalı mı geleceği. Ulaşım katmanı Sürüm 3 ile geliyor.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.exploreCity,
          label: 'Mesafe birimi',
          value: 'Kilometre',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Mesafe birimi',
            body:
                'Kilometre ve mil arasında seçim. Mesafeler işletme '
                'listesiyle birlikte görünmeye başlayacak.',
          ),
        ),
      ],
    );
  }
}

class _StorageGroup extends StatelessWidget {
  const _StorageGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Veri ve depolama',
      icon: AppIcons.storage,
      children: [
        SettingsRow(
          icon: AppIcons.offlineMode,
          label: 'Çevrimdışı şehir paketleri',
          subtitle: 'İndirilen şehirler ve kapladıkları alan',
          trailing: SettingsTrailing.premium,
          onTap: () => _soon(
            context,
            title: 'Çevrimdışı şehir paketleri',
            body:
                "Bir şehri indirip internetsiz gezebilme — Premium'un ana "
                'özelliği. Şehir haritası ve işletme verisi yerine '
                'oturduğunda açılıyor (Sürüm 3).',
          ),
        ),
        SettingsRow(
          icon: AppIcons.storage,
          label: 'Önbelleği temizle',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Önbelleği temizle',
            body:
                'Görseller ve geçici veriler için. Uygulama şu an haritayı '
                've il sınırlarını uygulamanın içinden okuyor, yani '
                'temizlenecek bir önbellek henüz oluşmuyor.',
          ),
        ),
      ],
    );
  }
}

class _SubscriptionGroup extends StatelessWidget {
  const _SubscriptionGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Abonelik ve ödeme',
      icon: AppIcons.payment,
      children: [
        SettingsRow(
          icon: AppIcons.premiumLock,
          label: 'CityMate Premium',
          subtitle: 'Çevrimdışı kullanım, reklamsız gezinme, temalar',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'CityMate Premium',
            body:
                'Aylık ve indirimli yıllık abonelik, 7 gün ücretsiz deneme. '
                'Ödeme uygulama mağazası üzerinden yapılacak ve abonelik '
                'sunucu tarafında doğrulanacak (Sürüm 2).',
          ),
        ),
        SettingsRow(
          icon: AppIcons.payment,
          label: 'Satın alımları geri yükle',
          subtitle: "Cihaz değiştirdiyseniz Premium'u geri getirir",
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Satın alımları geri yükle',
            body:
                'Mağaza hesabınıza bağlı aboneliği yeniden etkinleştirir ve '
                'tekrar ödeme istemez. Abonelikle birlikte açılıyor.',
          ),
        ),
      ],
    );
  }
}

class _LanguageGroup extends StatelessWidget {
  const _LanguageGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Dil ve bölge',
      icon: AppIcons.language,
      children: [
        SettingsRow(
          icon: AppIcons.language,
          label: 'Uygulama dili',
          value: 'Türkçe',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Uygulama dili',
            body:
                'Uygulama şu an tamamen Türkçe. İngilizce Sürüm 4 ile '
                'geliyor; o zaman burası bir seçim listesine dönüşecek.',
          ),
        ),
      ],
    );
  }
}

class _AccessibilityGroup extends StatelessWidget {
  const _AccessibilityGroup();

  @override
  Widget build(BuildContext context) {
    final reduced = context.reducedMotion;

    return SettingsGroup(
      title: 'Erişilebilirlik',
      icon: AppIcons.accessibility,
      footnote:
          'Harita görsel bir arayüz olduğu için liste görünümü tam donanımlı '
          'bir alternatiftir: haritada yapılabilen her filtreleme ve keşif '
          'listede de yapılabilir.',
      children: [
        SettingsRow(
          icon: AppIcons.accessibility,
          label: 'Hareketi azalt',
          subtitle: reduced
              ? 'Sistem ayarınızda açık — animasyonlar sadeleştirildi'
              : 'Sistem ayarınızdan yönetilir',
          value: reduced ? 'Açık' : 'Kapalı',
          trailing: SettingsTrailing.value,
          onTap: () => _soon(
            context,
            title: 'Hareketi azalt',
            body:
                'Uygulama telefonunuzun "hareketi azalt" ayarına uyar: bu '
                'ayar açıkken geçişler ve animasyonlar sadeleşir, hiçbiri '
                'gecikme yaratmaz. Uygulama içinden ayrı bir anahtar, sistem '
                'ayarını değiştirmek istemeyenler için gelecek.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.reveal,
          label: 'Yüksek kontrast',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Yüksek kontrast',
            body:
                'Metin ve yüzey kontrastını bir kademe artıran mod. Renk '
                'paletinin tamamı algısal olarak hesaplandığı için bu, '
                'paletin ikinci bir türevi olarak gelecek.',
          ),
        ),
      ],
    );
  }
}

class _SupportGroup extends StatelessWidget {
  const _SupportGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Yardım ve destek',
      icon: AppIcons.help,
      children: [
        SettingsRow(
          icon: AppIcons.help,
          label: 'Sık sorulan sorular',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Sık sorulan sorular',
            body:
                'Uygulamanın içinde okunabilen yardım içeriği. O ana kadar '
                'her soru için destek@citymate.app adresine yazabilirsiniz.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.mail,
          label: 'Destek talebi',
          subtitle: 'destek@citymate.app',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Destek talebi',
            body:
                'Uygulama içinden talep açma ve takip etme. Bugün '
                'destek@citymate.app adresine yazdığınız her e-posta aynı '
                'kuyruğa düşüyor.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.report,
          label: 'Hata veya sorun bildir',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Hata bildir',
            body:
                'Gördüğünüz sorunu ekran görüntüsüyle birlikte gönderme. '
                'Güvenlik açıkları için ayrı bir kanal var: '
                'security@citymate.app.',
          ),
        ),
        SettingsRow(
          icon: AppIcons.rate,
          label: 'Uygulamayı değerlendir',
          trailing: SettingsTrailing.soon,
          onTap: () => _soon(
            context,
            title: 'Uygulamayı değerlendir',
            body:
                'Mağaza değerlendirmesine yönlendirme — uygulama mağazada '
                'yayımlandığında çalışacak.',
          ),
        ),
      ],
    );
  }
}

class _LegalGroup extends StatelessWidget {
  const _LegalGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Hukuki ve uygulama hakkında',
      icon: AppIcons.legal,
      footnote:
          'Harita sınırları HDX idari sınır verisinden, harita altlığı '
          'OpenStreetMap katkıcılarından gelir. Ayrıntılı atıflar belgelerin '
          'içindedir.',
      children: [
        for (final document in LegalDocuments.byId.values)
          SettingsRow(
            icon: AppIcons.legal,
            label: document.title,
            onTap: () => context.push(AppRoutes.legalDocumentPath(document.id)),
          ),
        SettingsRow(
          icon: AppIcons.info,
          label: 'Sürüm notları',
          value: appVersion,
          trailing: SettingsTrailing.value,
          onTap: () => _soon(
            context,
            title: 'Sürüm notları',
            body:
                'Her yayında neyin değiştiğini anlatan kısa notlar. İlk '
                'mağaza sürümüyle birlikte burada olacak.',
          ),
        ),
      ],
    );
  }
}

class _SignOutRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingsGroup(
      title: 'Oturum',
      icon: AppIcons.signOut,
      children: [
        SettingsRow(
          icon: AppIcons.signOut,
          label: 'Çıkış yap',
          subtitle: 'Verileriniz hesabınızda kalır, geri döndüğünüzde yerinde',
          onTap: () => _confirmSignOut(context, ref),
        ),
      ],
    );
  }
}

// ── Dialogues and sheets ───────────────────────────────────────────────────

/// What a row marked *yakında* opens.
///
/// Not an apology and not a toast: a short sheet that says what the setting
/// will do and what it is waiting on, so the row is an answer rather than a
/// dead end (§1.6).
Future<void> _soon(
  BuildContext context, {
  required String title,
  required String body,
}) {
  return showAppBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final colors = sheetContext.colors;
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space3,
          AppSpacing.space2,
          AppSpacing.space3,
          AppSpacing.space3,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gradientMid.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    'YAKINDA',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.brand,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.space2),
            Text(
              title,
              style: AppTextStyles.headingLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.space1),
            Text(
              body,
              style: AppTextStyles.body.copyWith(
                color: colors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.space3),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Anladım'),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Explains what claiming a business involves before asking for anything.
///
/// The verification itself (phone, document or posted code) is its own
/// increment; this states the requirement plainly rather than opening a form
/// that cannot yet be completed.
Future<void> _showBusinessApplication(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('İşletme hesabı başvurusu'),
      content: const Text(
        'İşletmenizi CityMate üzerinde yönetmek için önce sahipliğini '
        'doğrulamamız gerekiyor: işletmenin kayıtlı telefonuna kod '
        'gönderilmesi, vergi levhası yüklenmesi ya da işletme adresine '
        'gönderilen kodun girilmesi.\n\n'
        'Başvuru akışı yakında bu ekrandan açılacak. O ana kadar '
        'destek@citymate.app adresine yazarak başvurabilirsiniz.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Anladım'),
        ),
      ],
    ),
  );
}

/// Deleting is irreversible, so the dialogue says what goes with it.
///
/// §4 asks for the explanation to be part of the act rather than a line in a
/// document somewhere: reviews, favourites, appointments and the consent
/// record all cascade from the account row, and someone pressing this is
/// entitled to know that before it happens rather than after.
Future<void> _confirmDeletion(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hesabınız silinsin mi?'),
      content: const Text(
        'Hesabınızla birlikte adınız, yorumlarınız, puanlarınız, favori '
        'listeleriniz, randevularınız ve verdiğiniz onayların kaydı '
        'kalıcı olarak silinir.\n\n'
        'Bu işlem geri alınamaz. Aynı e-posta ile yeniden kayıt '
        'olabilirsiniz, ama eski verileriniz geri gelmez.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Hesabımı sil'),
        ),
      ],
    ),
  );

  if (!(confirmed ?? false) || !context.mounted) return;

  try {
    await ref.read(authRepositoryProvider).deleteAccount();
    if (!context.mounted) return;
    context.go(AppRoutes.home);
  } on AuthFailure catch (failure) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(authFailureMessage(failure))));
  }
}

Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Çıkış yapılsın mı?'),
      content: const Text(
        'Favorileriniz ve yorumlarınız hesabınızda kalır; tekrar giriş '
        'yaptığınızda hepsi yerinde olur.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Çıkış yap'),
        ),
      ],
    ),
  );

  if (!(confirmed ?? false)) return;
  await ref.read(authControllerProvider.notifier).signOut();
  if (!context.mounted) return;
  // Leaves explicitly rather than waiting for the guard: this screen is
  // usually reached with push, and go_router reports the stack base as the
  // location for pushed routes, so a refresh-driven redirect would not see
  // that the user is standing on a guarded screen.
  context.canPop() ? context.pop() : context.go(AppRoutes.home);
}

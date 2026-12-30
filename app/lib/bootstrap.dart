import 'package:app_links/app_links.dart';
import 'package:citymate/app.dart';
import 'package:citymate/core/auth/app_lock_controller.dart';
import 'package:citymate/core/auth/app_lock_service.dart';
import 'package:citymate/core/auth/secure_session_storage.dart';
import 'package:citymate/core/auth/session_persistence.dart';
import 'package:citymate/core/config/env_config.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/application/second_factor_provider.dart';
import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:citymate/features/discovery/data/discovery_repository.dart';
import 'package:citymate/features/premium/data/premium_repository.dart';
import 'package:citymate/features/premium/data/purchase_restore.dart';
import 'package:citymate/features/settings/data/account_export.dart';
import 'package:citymate/features/settings/data/device_sessions_repository.dart';
import 'package:citymate/features/settings/data/issue_report.dart';
import 'package:citymate/features/settings/data/linked_accounts_repository.dart';
import 'package:citymate/features/settings/data/location_repository.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/data/phone_change_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Composition root.
///
/// Everything that needs to exist before the first frame is awaited here
/// and injected into the provider graph as an override, so no provider has
/// to be an [AsyncNotifier] just to wait for start-up. That keeps the
/// widget layer synchronous and, more usefully, keeps the ordering of
/// start-up in one readable place.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // **A build without its configuration says so on screen.** Throwing here
  // is right — nothing below can work — but an unhandled exception before
  // the first frame kills the app with no window at all: the launcher icon
  // is tapped and nothing happens, and the reason is only visible to
  // someone reading logcat. That is what a run started without
  // --dart-define-from-file looked like, and it looked like a broken app
  // rather than a mis-started one.
  if (!EnvConfig.isConfigured) {
    runApp(const _MisconfiguredApp());
    return;
  }

  final prefs = await SharedPreferences.getInstance();

  const secureStorage = SecureSessionStorage();
  final sessions = SessionPersistence(secureStorage);
  await Supabase.initialize(
    url: EnvConfig.supabaseUrl,
    publishableKey: EnvConfig.supabasePublishableKey,
    // Coarse display label only. No device identifier, OS version or model.
    headers: {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        'User-Agent': 'CityMate/Android',
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
        'User-Agent': 'CityMate/iOS',
    },
    // §1.8: the refresh token belongs in the Keystore/Keychain, not in the
    // SharedPreferences file supabase_flutter uses by default.
    authOptions: FlutterAuthClientOptions(
      localStorage: sessions,
      pkceAsyncStorage: secureStorage,
      // Handle only the registered PKCE callback in the repository.
      detectSessionInUri: false,
    ),
  );

  final messenger = GlobalKey<ScaffoldMessengerState>();
  final authRepository = SupabaseAuthRepository(
    Supabase.instance.client,
    sessions: sessions,
    authLinks: AppLinks().uriLinkStream,
    onLinkFailure: () {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          messenger.currentState
            ?..clearSnackBars()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Bağlantı açılamadı. Lütfen yeniden deneyin veya yeni bir bağlantı isteyin.',
                ),
              ),
            );
        })
        ..ensureVisualUpdate();
    },
  );

  runApp(
    ProviderScope(
      overrides: [
        appLockServiceProvider.overrideWithValue(PlatformAppLockService()),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(authRepository),
        secondFactorProvider.overrideWith(
          (ref) => authRepository.secondFactors(
            () => ref.read(authControllerProvider),
          ),
        ),
        discoveryRepositoryProvider.overrideWith(
          (ref) => SupabaseDiscoveryRepository(
            Supabase.instance.client,
            () => ref.read(authControllerProvider),
          ),
        ),
        accountExporterProvider.overrideWith(
          (ref) => AccountExporter(
            SupabaseExportApi(Supabase.instance.client),
            () => ref.read(authControllerProvider),
            unlocked: () {
              final lock = ref.read(appLockControllerProvider);
              return !lock.locked &&
                  !lock.loading &&
                  !lock.readFailed &&
                  WidgetsBinding.instance.lifecycleState ==
                      AppLifecycleState.resumed;
            },
          ),
        ),
        deviceSessionsRepositoryProvider.overrideWith(
          (ref) => SupabaseDeviceSessionsRepository(
            Supabase.instance.client,
            () => ref.read(authControllerProvider),
          ),
        ),
        locationRepositoryProvider.overrideWith(
          (ref) => SupabaseLocationRepository(
            Supabase.instance.client,
            prefs,
            () => ref.read(authControllerProvider),
          ),
        ),
        issueReporterProvider.overrideWith(
          (ref) => IssueReporter.supabase(
            Supabase.instance.client,
            () => ref.read(authControllerProvider),
          ),
        ),
        linkedAccountsRepositoryProvider.overrideWith(
          (ref) => SupabaseLinkedAccountsRepository(
            Supabase.instance.client,
            EnvConfig.supabaseUrl,
            () => ref.read(authControllerProvider),
          ),
        ),
        notificationRepositoryProvider.overrideWith(
          (ref) => SupabaseNotificationRepository(
            Supabase.instance.client,
            () => ref.read(authControllerProvider),
          ),
        ),
        premiumRepositoryProvider.overrideWith(
          (ref) => PremiumRepository.supabase(
            Supabase.instance.client,
            () => ref.read(authControllerProvider),
          ),
        ),
        purchaseRestoreProvider.overrideWith(
          (ref) => PurchaseRestore.supabase(
            Supabase.instance.client,
            () => ref.read(authControllerProvider),
          ),
        ),
        phoneChangeRepositoryProvider.overrideWithValue(
          SupabasePhoneChangeRepository(Supabase.instance.client),
        ),
      ],
      child: CityMateApp(messengerKey: messenger),
    ),
  );
}

/// The developer screen for builds missing their Supabase configuration.
/// Static palette tokens work before the app theme and services are ready.
class _MisconfiguredApp extends StatelessWidget {
  const _MisconfiguredApp();

  @override
  Widget build(BuildContext context) {
    // Const all the way down: the message is a const String, so the whole
    // screen is built once and never rebuilt.
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: AppColors.darkBackground,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Yapılandırma eksik\n\n'
              '${EnvConfig.missingConfigurationMessage}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.darkTextPrimary,
                fontSize: 15,
                height: 1.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

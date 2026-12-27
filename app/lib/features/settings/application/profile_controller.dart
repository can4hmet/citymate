import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef SettingsProfile = ({AppUser user, bool saving});

final AsyncNotifierProvider<ProfileController, SettingsProfile?>
profileControllerProvider =
    AsyncNotifierProvider.autoDispose<ProfileController, SettingsProfile?>(
      ProfileController.new,
      retry: (_, _) => null,
    );

/// Watches the accepted session. Editing the profile must not send a new
/// authentication event or restart the registration guard.
class ProfileController extends AsyncNotifier<SettingsProfile?> {
  @override
  Future<SettingsProfile?> build() async {
    final session = ref.watch(authControllerProvider);
    final user = session.user;
    if (user == null ||
        session.needsRegistration ||
        session.requiresPasswordReset) {
      return null;
    }
    final profile = await ref
        .watch(authRepositoryProvider)
        .readProfile(user.id);
    return (user: profile, saving: false);
  }

  Future<void> save(
    AuthState session,
    String name,
    ProfileAvatar? avatar,
  ) async {
    final profile = state.asData?.value;
    if (profile == null ||
        profile.saving ||
        !identical(ref.read(authControllerProvider), session) ||
        profile.user.id != session.user?.id) {
      throw const AuthFailure.invalidCredentials();
    }
    // Persist the in-flight status if Settings is closed and reopened.
    final request = ref;
    // The notifier can outlive a sign-out and even a new sign-in by the
    // same user. Only the session that started this save may publish it.
    bool stillCurrent() =>
        request.mounted &&
        identical(request.read(authControllerProvider), session);
    final link = request.keepAlive();
    state = AsyncData((user: profile.user, saving: true));
    try {
      final updated = await request
          .read(authRepositoryProvider)
          .updateProfile(
            userId: profile.user.id,
            displayName: name == profile.user.displayName.trim() ? null : name,
            avatar: avatar == profile.user.avatar ? null : (value: avatar),
          );
      if (stillCurrent()) state = AsyncData((user: updated, saving: false));
    } on Object {
      if (stillCurrent()) state = AsyncData(profile);
      rethrow;
    } finally {
      link.close();
    }
  }
}

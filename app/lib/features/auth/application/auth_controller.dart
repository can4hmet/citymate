import 'package:citymate/features/auth/domain/auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The identity provider in use.
///
/// Deliberately unimplemented rather than defaulting to the fake. A fake
/// default would mean that forgetting the override in a release build
/// produces an app that *works* — signing people into an in-memory store
/// that forgets them on restart and never talks to the server. Throwing
/// turns that mistake into an immediate, obvious failure instead of a
/// subtle one.
///
/// bootstrap.dart overrides it with `SupabaseAuthRepository`; tests
/// override it with `FakeAuthRepository`.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  throw UnimplementedError(
    'authRepositoryProvider must be overridden in ProviderScope',
  );
});

/// Who is signed in, kept live for the whole app.
///
/// A plain [NotifierProvider] rather than an autoDispose one: routing
/// reads this on every navigation, and letting it dispose between reads
/// would re-enter [AuthUnknown] and bounce the user to the splash screen
/// mid-session.
final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final repository = ref.watch(authRepositoryProvider);

    final subscription = repository.authStateChanges().listen((next) {
      state = next;
    });
    ref.onDispose(subscription.cancel);

    return repository.currentState;
  }

  /// Ends the session. Kept here rather than on a screen because signing
  /// out is reachable from several places and must behave identically
  /// from all of them.
  ///
  /// Does not rethrow: a sign-out that fails to reach the server has still
  /// cleared the local session, and leaving the user apparently signed in
  /// because the network was down would be worse than the lost round trip.
  Future<void> signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on Object {
      state = const AuthState.guest();
    }
  }
}

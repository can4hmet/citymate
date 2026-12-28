import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/email_change.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool canEditEmail(AuthState session) =>
    !session.needsRegistration &&
    !session.requiresPasswordReset &&
    (session.user?.isEmailConfirmed ?? false) &&
    (session.user?.email?.isNotEmpty ?? false);

final NotifierProvider<EmailChangeController, EmailStatus> emailChangeProvider =
    NotifierProvider.autoDispose<EmailChangeController, EmailStatus>(
      EmailChangeController.new,
    );

class EmailStatus {
  const EmailStatus({
    this.info,
    this.busy = false,
    this.failure,
    this.confirmed = false,
  });
  final EmailChange? info;
  final bool busy;
  final AuthFailure? failure;
  final bool confirmed;
}

/// The Settings row keeps this alive while the user checks both inboxes,
/// including when the sheet is closed. Never poll or persist the address.
class EmailChangeController extends Notifier<EmailStatus> {
  @override
  EmailStatus build() {
    ref.watch(authControllerProvider.select((session) => session.sessionKey));
    final lifecycle = AppLifecycleListener(
      onResume: () {
        if (state.info?.pending != null) unawaited(sync());
      },
    );
    ref.onDispose(lifecycle.dispose);
    return const EmailStatus();
  }

  Future<void> sync({String? email}) => _run(
    (repository, id) => email == null
        ? repository.readEmailChange(id)
        : repository.requestEmailChange(userId: id, email: email),
  );

  void clearCodeError() {
    if (state.failure is InvalidCodeFailure) {
      state = EmailStatus(info: state.info);
    }
  }

  // The code goes straight to Auth. Never put it in provider state.
  Future<EmailChange?> verify(
    EmailChange expected,
    String email,
    String code,
  ) async {
    if (!identical(state.info, expected) ||
        !expected.accepts(email) ||
        !RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      return null;
    }
    return _run(
      (repository, id) => repository.verifyEmailChange(
        userId: id,
        expected: expected,
        email: email,
        code: code,
      ),
    );
  }

  Future<EmailChange?> _run(
    Future<EmailChange> Function(AuthRepository, String) operation,
  ) async {
    final request = ref;
    final session = request.read(authControllerProvider);
    if (state.busy || !canEditEmail(session)) return null;
    final id = session.user!.id;
    final repository = request.read(authRepositoryProvider);
    final previous = state.info;
    state = EmailStatus(info: previous, busy: true);
    bool active() =>
        request.mounted &&
        identical(
          request.read(authControllerProvider).sessionKey,
          session.sessionKey,
        );
    try {
      final result = await operation(
        repository,
        id,
      ).timeout(const Duration(seconds: 12));
      if (!active()) return null;
      state = EmailStatus(
        info: result,
        confirmed:
            result.pending == null && previous?.pending == result.current,
      );
      return result;
    } on Object catch (error) {
      if (!active()) return null;
      state = EmailStatus(
        info: previous,
        failure: switch (error) {
          AuthFailure() => error,
          TimeoutException() => const AuthFailure.network(),
          _ => const AuthFailure.unexpected('email_change'),
        },
      );
      return null;
    }
  }
}

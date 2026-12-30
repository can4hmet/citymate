import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:flutter/foundation.dart';

/// Who is using the app right now.
///
/// [AuthGuest] is a first-class state, not an error and not "logged out".
/// CLAUDE.md §1.11 says a visitor may explore freely and is only sent to
/// sign in when they try to review, book or favourite something — so most
/// of the product must work perfectly well in this state, and modelling it
/// as an absence would invite screens to treat it as a problem.
///
/// [AuthUnknown] exists only while a stored session is being read from
/// secure storage at start-up. Routing must wait it out rather than guess,
/// or a returning user is briefly bounced to the sign-in screen before
/// their session loads — which looks like being signed out.
@immutable
sealed class AuthState {
  const AuthState();

  const factory AuthState.unknown() = AuthUnknown;
  const factory AuthState.guest() = AuthGuest;
  const factory AuthState.authenticated(
    AppUser user, {
    Object? sessionKey,
    bool requiresSecondFactor,
    bool requiresPasswordReset,
    RegistrationStatus registration,
  }) = AuthAuthenticated;

  /// The signed-in person, or null when nobody is.
  AppUser? get user => switch (this) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  /// In-memory identity only, never a token. A new sign-in gets a new
  /// identity even if all fields, including the user ID, are identical.
  Object get sessionKey => this;

  bool get isAuthenticated => this is AuthAuthenticated;

  bool get requiresSecondFactor => false;

  /// A recovery session can only set a password or sign out.
  bool get requiresPasswordReset => false;

  bool get needsRegistration =>
      this is AuthAuthenticated &&
      (this as AuthAuthenticated).registration != RegistrationStatus.accepted;

  /// True only once we actually know. Guards must not act before this.
  bool get isResolved => this is! AuthUnknown;
}

final class AuthUnknown extends AuthState {
  const AuthUnknown();
}

final class AuthGuest extends AuthState {
  const AuthGuest();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(
    this.authenticatedUser, {
    Object? sessionKey,
    this.requiresPasswordReset = false,
    this.requiresSecondFactor = false,
    this.registration = RegistrationStatus.checking,
  }) : _sessionKey = sessionKey;

  final Object? _sessionKey;
  @override
  Object get sessionKey => _sessionKey ?? this;

  final AppUser authenticatedUser;
  final RegistrationStatus registration;

  @override
  final bool requiresPasswordReset;

  @override
  final bool requiresSecondFactor;

  @override
  AppUser get user => authenticatedUser;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthAuthenticated &&
          other.authenticatedUser == authenticatedUser &&
          other.requiresPasswordReset == requiresPasswordReset &&
          other.requiresSecondFactor == requiresSecondFactor &&
          other.registration == registration;

  @override
  int get hashCode => Object.hash(
    authenticatedUser,
    requiresPasswordReset,
    requiresSecondFactor,
    registration,
  );
}

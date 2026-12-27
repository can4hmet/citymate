import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:flutter/foundation.dart';

/// Which side of the platform an account belongs to (CLAUDE.md §1.11:
/// "hesap türü seçimi (kullanıcı/işletme)").
///
/// The value is chosen at sign-up but is **not** the user's to change
/// afterwards: §6 requires a business claim to be verified before it
/// counts. The database enforces that by withholding the column from the
/// client's update grant, so this type is only ever read here.
enum AccountType {
  user('user'),
  business('business')
  ;

  const AccountType(this.wireValue);

  /// What the column stores. Kept explicit so renaming a Dart constant
  /// cannot silently change what is written to the database.
  final String wireValue;

  static AccountType fromWire(String? value) => switch (value) {
    'business' => AccountType.business,
    _ => AccountType.user,
  };
}

/// The signed-in person, as the app needs them.
///
/// Deliberately not a mirror of Supabase's `User`: that type carries app
/// metadata, provider tokens and identity records that no screen should be
/// reading. Mapping down to this at the data boundary means a widget
/// cannot reach a refresh token even by accident.
@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.displayName,
    required this.accountType,
    required this.isEmailConfirmed,
    this.email,
    this.avatar,
  });

  final String id;
  final String displayName;
  final AccountType accountType;

  /// Null when the account was created by a route that does not carry one.
  final String? email;

  /// Provided by the private profile row, never by auth metadata.
  final ProfileAvatar? avatar;

  /// Until this is true the account exists but has not proven the address
  /// belongs to it, so §1.11's verification step is still outstanding.
  final bool isEmailConfirmed;

  AppUser copyWith({
    String? displayName,
    AccountType? accountType,
    String? email,
    AvatarEdit? avatar,
    bool? isEmailConfirmed,
  }) {
    return AppUser(
      id: id,
      displayName: displayName ?? this.displayName,
      accountType: accountType ?? this.accountType,
      email: email ?? this.email,
      avatar: avatar == null ? this.avatar : avatar.value,
      isEmailConfirmed: isEmailConfirmed ?? this.isEmailConfirmed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppUser &&
          other.id == id &&
          other.displayName == displayName &&
          other.accountType == accountType &&
          other.email == email &&
          other.avatar == avatar &&
          other.isEmailConfirmed == isEmailConfirmed;

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    accountType,
    email,
    avatar,
    isEmailConfirmed,
  );

  /// No email, no name — logs and crash reports must not carry either
  /// (§1.7: "kişisel veri bu kayıtlara yazılmaz").
  @override
  String toString() => 'AppUser($id, ${accountType.wireValue})';
}

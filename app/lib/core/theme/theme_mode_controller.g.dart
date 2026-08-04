// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_mode_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Must be overridden in the root [ProviderScope] with the awaited
/// [SharedPreferences] instance (see bootstrap.dart). Left unimplemented
/// here so a missing override fails loudly instead of silently using the
/// wrong store.

@ProviderFor(sharedPreferences)
const sharedPreferencesProvider = SharedPreferencesProvider._();

/// Must be overridden in the root [ProviderScope] with the awaited
/// [SharedPreferences] instance (see bootstrap.dart). Left unimplemented
/// here so a missing override fails loudly instead of silently using the
/// wrong store.

final class SharedPreferencesProvider
    extends
        $FunctionalProvider<
          SharedPreferences,
          SharedPreferences,
          SharedPreferences
        >
    with $Provider<SharedPreferences> {
  /// Must be overridden in the root [ProviderScope] with the awaited
  /// [SharedPreferences] instance (see bootstrap.dart). Left unimplemented
  /// here so a missing override fails loudly instead of silently using the
  /// wrong store.
  const SharedPreferencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharedPreferencesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharedPreferencesHash();

  @$internal
  @override
  $ProviderElement<SharedPreferences> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SharedPreferences create(Ref ref) {
    return sharedPreferences(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharedPreferences value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharedPreferences>(value),
    );
  }
}

String _$sharedPreferencesHash() => r'98f63376f52c5d86a41d57af2db15810d27f528b';

/// Persisted theme-mode selection. Defaults to [ThemeMode.dark] per
/// CLAUDE.md §10 ("Varsayılan koyu mod") — a deliberate reading of that
/// wording as "dark unless the user opts into light," not "follow system."

@ProviderFor(ThemeModeController)
const themeModeControllerProvider = ThemeModeControllerProvider._();

/// Persisted theme-mode selection. Defaults to [ThemeMode.dark] per
/// CLAUDE.md §10 ("Varsayılan koyu mod") — a deliberate reading of that
/// wording as "dark unless the user opts into light," not "follow system."
final class ThemeModeControllerProvider
    extends $NotifierProvider<ThemeModeController, ThemeMode> {
  /// Persisted theme-mode selection. Defaults to [ThemeMode.dark] per
  /// CLAUDE.md §10 ("Varsayılan koyu mod") — a deliberate reading of that
  /// wording as "dark unless the user opts into light," not "follow system."
  const ThemeModeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeModeControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeModeControllerHash();

  @$internal
  @override
  ThemeModeController create() => ThemeModeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeMode>(value),
    );
  }
}

String _$themeModeControllerHash() =>
    r'dd97f9a323ab652b636b4fe9cab031bbe0a8108a';

/// Persisted theme-mode selection. Defaults to [ThemeMode.dark] per
/// CLAUDE.md §10 ("Varsayılan koyu mod") — a deliberate reading of that
/// wording as "dark unless the user opts into light," not "follow system."

abstract class _$ThemeModeController extends $Notifier<ThemeMode> {
  ThemeMode build();
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build();
    final ref = this.ref as $Ref<ThemeMode, ThemeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeMode, ThemeMode>,
              ThemeMode,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}

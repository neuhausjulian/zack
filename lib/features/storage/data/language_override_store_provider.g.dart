// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'language_override_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [LanguageOverrideStore] the language-override
/// Notifier reads and writes the forced locale through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsLanguageOverrideStore], while
/// unit tests override it with an in-memory fake via
/// `languageOverrideStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.

@ProviderFor(languageOverrideStore)
final languageOverrideStoreProvider = LanguageOverrideStoreProvider._();

/// The injection seam for the [LanguageOverrideStore] the language-override
/// Notifier reads and writes the forced locale through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsLanguageOverrideStore], while
/// unit tests override it with an in-memory fake via
/// `languageOverrideStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.

final class LanguageOverrideStoreProvider
    extends
        $FunctionalProvider<
          LanguageOverrideStore,
          LanguageOverrideStore,
          LanguageOverrideStore
        >
    with $Provider<LanguageOverrideStore> {
  /// The injection seam for the [LanguageOverrideStore] the language-override
  /// Notifier reads and writes the forced locale through.
  ///
  /// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
  /// the `shared_preferences`-backed [SharedPrefsLanguageOverrideStore], while
  /// unit tests override it with an in-memory fake via
  /// `languageOverrideStoreProvider.overrideWithValue(fake)` so no plugin is
  /// touched under the VM.
  LanguageOverrideStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'languageOverrideStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$languageOverrideStoreHash();

  @$internal
  @override
  $ProviderElement<LanguageOverrideStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LanguageOverrideStore create(Ref ref) {
    return languageOverrideStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LanguageOverrideStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LanguageOverrideStore>(value),
    );
  }
}

String _$languageOverrideStoreHash() =>
    r'e198da0292adafb1a69e2662061e35aa5eef17a8';

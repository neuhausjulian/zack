// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [OnboardingStore] the composition root reads to
/// decide whether a fresh install runs onboarding.
///
/// Mirrors `pickedTreeStoreProvider` (D009/D016): production resolves to the
/// `shared_preferences`-backed [SharedPrefsOnboardingStore], while unit tests
/// override it with an in-memory fake via
/// `onboardingStoreProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.

@ProviderFor(onboardingStore)
final onboardingStoreProvider = OnboardingStoreProvider._();

/// The injection seam for the [OnboardingStore] the composition root reads to
/// decide whether a fresh install runs onboarding.
///
/// Mirrors `pickedTreeStoreProvider` (D009/D016): production resolves to the
/// `shared_preferences`-backed [SharedPrefsOnboardingStore], while unit tests
/// override it with an in-memory fake via
/// `onboardingStoreProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.

final class OnboardingStoreProvider
    extends
        $FunctionalProvider<OnboardingStore, OnboardingStore, OnboardingStore>
    with $Provider<OnboardingStore> {
  /// The injection seam for the [OnboardingStore] the composition root reads to
  /// decide whether a fresh install runs onboarding.
  ///
  /// Mirrors `pickedTreeStoreProvider` (D009/D016): production resolves to the
  /// `shared_preferences`-backed [SharedPrefsOnboardingStore], while unit tests
  /// override it with an in-memory fake via
  /// `onboardingStoreProvider.overrideWithValue(fake)` so no plugin is touched
  /// under the VM.
  OnboardingStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingStoreHash();

  @$internal
  @override
  $ProviderElement<OnboardingStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OnboardingStore create(Ref ref) {
    return onboardingStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingStore>(value),
    );
  }
}

String _$onboardingStoreHash() => r'ba0c8c977af879d08787b0d723e1d67775c2bf3b';

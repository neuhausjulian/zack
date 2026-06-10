// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'language_override_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The live-flip engine for the in-app language override (S03/M006).
///
/// Holds the current forced [Locale] (or `null` for *follow-system*) that
/// `MaterialApp.router` watches via `locale:`. At construction it returns
/// `null` synchronously and kicks off an unawaited load of the persisted
/// override through [languageOverrideStoreProvider]; the one-frame
/// system-locale render
/// before the load resolves is the correct fallback anyway (D036). [set] writes
/// through the store AND updates state, so the strings flip live (no restart)
/// and the choice survives relaunch.
///
/// Plain [Locale]? (not AsyncValue) is sufficient here: there is no error or
/// loading state worth surfacing to the UI -- the absence of an override simply
/// means follow-system. Each [set] `debugPrint`s the resolved language code
/// (`en`|`de`|`system`, no PII) so a future agent can read the flip off logcat,
/// mirroring `OnboardingController`'s debugPrint discipline.

@ProviderFor(LanguageOverride)
final languageOverrideProvider = LanguageOverrideProvider._();

/// The live-flip engine for the in-app language override (S03/M006).
///
/// Holds the current forced [Locale] (or `null` for *follow-system*) that
/// `MaterialApp.router` watches via `locale:`. At construction it returns
/// `null` synchronously and kicks off an unawaited load of the persisted
/// override through [languageOverrideStoreProvider]; the one-frame
/// system-locale render
/// before the load resolves is the correct fallback anyway (D036). [set] writes
/// through the store AND updates state, so the strings flip live (no restart)
/// and the choice survives relaunch.
///
/// Plain [Locale]? (not AsyncValue) is sufficient here: there is no error or
/// loading state worth surfacing to the UI -- the absence of an override simply
/// means follow-system. Each [set] `debugPrint`s the resolved language code
/// (`en`|`de`|`system`, no PII) so a future agent can read the flip off logcat,
/// mirroring `OnboardingController`'s debugPrint discipline.
final class LanguageOverrideProvider
    extends $NotifierProvider<LanguageOverride, Locale?> {
  /// The live-flip engine for the in-app language override (S03/M006).
  ///
  /// Holds the current forced [Locale] (or `null` for *follow-system*) that
  /// `MaterialApp.router` watches via `locale:`. At construction it returns
  /// `null` synchronously and kicks off an unawaited load of the persisted
  /// override through [languageOverrideStoreProvider]; the one-frame
  /// system-locale render
  /// before the load resolves is the correct fallback anyway (D036). [set] writes
  /// through the store AND updates state, so the strings flip live (no restart)
  /// and the choice survives relaunch.
  ///
  /// Plain [Locale]? (not AsyncValue) is sufficient here: there is no error or
  /// loading state worth surfacing to the UI -- the absence of an override simply
  /// means follow-system. Each [set] `debugPrint`s the resolved language code
  /// (`en`|`de`|`system`, no PII) so a future agent can read the flip off logcat,
  /// mirroring `OnboardingController`'s debugPrint discipline.
  LanguageOverrideProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'languageOverrideProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$languageOverrideHash();

  @$internal
  @override
  LanguageOverride create() => LanguageOverride();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Locale? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Locale?>(value),
    );
  }
}

String _$languageOverrideHash() => r'50603a7df8ac961b93eedbdf146cd36c1fd99e41';

/// The live-flip engine for the in-app language override (S03/M006).
///
/// Holds the current forced [Locale] (or `null` for *follow-system*) that
/// `MaterialApp.router` watches via `locale:`. At construction it returns
/// `null` synchronously and kicks off an unawaited load of the persisted
/// override through [languageOverrideStoreProvider]; the one-frame
/// system-locale render
/// before the load resolves is the correct fallback anyway (D036). [set] writes
/// through the store AND updates state, so the strings flip live (no restart)
/// and the choice survives relaunch.
///
/// Plain [Locale]? (not AsyncValue) is sufficient here: there is no error or
/// loading state worth surfacing to the UI -- the absence of an override simply
/// means follow-system. Each [set] `debugPrint`s the resolved language code
/// (`en`|`de`|`system`, no PII) so a future agent can read the flip off logcat,
/// mirroring `OnboardingController`'s debugPrint discipline.

abstract class _$LanguageOverride extends $Notifier<Locale?> {
  Locale? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<Locale?, Locale?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Locale?, Locale?>,
              Locale?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

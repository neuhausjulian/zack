// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'date_time_format_preference_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [DateTimeFormatPreferenceStore] the settings
/// controller and render sites read the persisted format choices through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsDateTimeFormatPreferenceStore],
/// while unit tests override it with an in-memory fake via
/// `dateTimeFormatPreferenceStoreProvider.overrideWithValue(fake)` so no plugin
/// is touched under the VM.

@ProviderFor(dateTimeFormatPreferenceStore)
final dateTimeFormatPreferenceStoreProvider =
    DateTimeFormatPreferenceStoreProvider._();

/// The injection seam for the [DateTimeFormatPreferenceStore] the settings
/// controller and render sites read the persisted format choices through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsDateTimeFormatPreferenceStore],
/// while unit tests override it with an in-memory fake via
/// `dateTimeFormatPreferenceStoreProvider.overrideWithValue(fake)` so no plugin
/// is touched under the VM.

final class DateTimeFormatPreferenceStoreProvider
    extends
        $FunctionalProvider<
          DateTimeFormatPreferenceStore,
          DateTimeFormatPreferenceStore,
          DateTimeFormatPreferenceStore
        >
    with $Provider<DateTimeFormatPreferenceStore> {
  /// The injection seam for the [DateTimeFormatPreferenceStore] the settings
  /// controller and render sites read the persisted format choices through.
  ///
  /// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
  /// the `shared_preferences`-backed [SharedPrefsDateTimeFormatPreferenceStore],
  /// while unit tests override it with an in-memory fake via
  /// `dateTimeFormatPreferenceStoreProvider.overrideWithValue(fake)` so no plugin
  /// is touched under the VM.
  DateTimeFormatPreferenceStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dateTimeFormatPreferenceStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dateTimeFormatPreferenceStoreHash();

  @$internal
  @override
  $ProviderElement<DateTimeFormatPreferenceStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTimeFormatPreferenceStore create(Ref ref) {
    return dateTimeFormatPreferenceStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTimeFormatPreferenceStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTimeFormatPreferenceStore>(
        value,
      ),
    );
  }
}

String _$dateTimeFormatPreferenceStoreHash() =>
    r'a3eaae21fea4ef26e36403eda98594010b91ef9e';

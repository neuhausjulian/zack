// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'geo_tag_preference_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [GeoTagPreferenceStore] the capture controller
/// reads the off-by-default geo-tag preference through.
///
/// Mirrors `pickedTreeStoreProvider`/`entryRepositoryProvider` (D009/D016):
/// production resolves to the `shared_preferences`-backed
/// [SharedPrefsGeoTagPreferenceStore], while unit tests override it with an
/// in-memory fake via `geoTagPreferenceStoreProvider.overrideWithValue(fake)`
/// so no plugin is touched under the VM.

@ProviderFor(geoTagPreferenceStore)
final geoTagPreferenceStoreProvider = GeoTagPreferenceStoreProvider._();

/// The injection seam for the [GeoTagPreferenceStore] the capture controller
/// reads the off-by-default geo-tag preference through.
///
/// Mirrors `pickedTreeStoreProvider`/`entryRepositoryProvider` (D009/D016):
/// production resolves to the `shared_preferences`-backed
/// [SharedPrefsGeoTagPreferenceStore], while unit tests override it with an
/// in-memory fake via `geoTagPreferenceStoreProvider.overrideWithValue(fake)`
/// so no plugin is touched under the VM.

final class GeoTagPreferenceStoreProvider
    extends
        $FunctionalProvider<
          GeoTagPreferenceStore,
          GeoTagPreferenceStore,
          GeoTagPreferenceStore
        >
    with $Provider<GeoTagPreferenceStore> {
  /// The injection seam for the [GeoTagPreferenceStore] the capture controller
  /// reads the off-by-default geo-tag preference through.
  ///
  /// Mirrors `pickedTreeStoreProvider`/`entryRepositoryProvider` (D009/D016):
  /// production resolves to the `shared_preferences`-backed
  /// [SharedPrefsGeoTagPreferenceStore], while unit tests override it with an
  /// in-memory fake via `geoTagPreferenceStoreProvider.overrideWithValue(fake)`
  /// so no plugin is touched under the VM.
  GeoTagPreferenceStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'geoTagPreferenceStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$geoTagPreferenceStoreHash();

  @$internal
  @override
  $ProviderElement<GeoTagPreferenceStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GeoTagPreferenceStore create(Ref ref) {
    return geoTagPreferenceStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GeoTagPreferenceStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GeoTagPreferenceStore>(value),
    );
  }
}

String _$geoTagPreferenceStoreHash() =>
    r'd03d3a2afd22fa6d252fa30008a804eb72b838af';

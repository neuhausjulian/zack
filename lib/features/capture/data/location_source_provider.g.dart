// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_source_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [LocationSource] the capture controller acquires
/// a capture-time fix through on the geo-tag ON path.
///
/// Mirrors `cameraPlatformProvider`/`geoTagPreferenceStoreProvider`
/// (D009/D037): production resolves to the `android.location.*`-backed
/// [RealLocationSource], while unit tests override it with an in-memory
/// `FakeLocationSource` via `locationSourceProvider.overrideWithValue(fake)`
/// so no plugin is touched under the VM.

@ProviderFor(locationSource)
final locationSourceProvider = LocationSourceProvider._();

/// The injection seam for the [LocationSource] the capture controller acquires
/// a capture-time fix through on the geo-tag ON path.
///
/// Mirrors `cameraPlatformProvider`/`geoTagPreferenceStoreProvider`
/// (D009/D037): production resolves to the `android.location.*`-backed
/// [RealLocationSource], while unit tests override it with an in-memory
/// `FakeLocationSource` via `locationSourceProvider.overrideWithValue(fake)`
/// so no plugin is touched under the VM.

final class LocationSourceProvider
    extends $FunctionalProvider<LocationSource, LocationSource, LocationSource>
    with $Provider<LocationSource> {
  /// The injection seam for the [LocationSource] the capture controller acquires
  /// a capture-time fix through on the geo-tag ON path.
  ///
  /// Mirrors `cameraPlatformProvider`/`geoTagPreferenceStoreProvider`
  /// (D009/D037): production resolves to the `android.location.*`-backed
  /// [RealLocationSource], while unit tests override it with an in-memory
  /// `FakeLocationSource` via `locationSourceProvider.overrideWithValue(fake)`
  /// so no plugin is touched under the VM.
  LocationSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'locationSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$locationSourceHash();

  @$internal
  @override
  $ProviderElement<LocationSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocationSource create(Ref ref) {
    return locationSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocationSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocationSource>(value),
    );
  }
}

String _$locationSourceHash() => r'fe93956bacb6c1b7e27201b2bab6656a707b040b';

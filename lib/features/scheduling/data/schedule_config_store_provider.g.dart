// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schedule_config_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [ScheduleConfigStore] that S02/S03 read the
/// scheduling window config through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsScheduleConfigStore], while unit
/// tests override it with an in-memory fake via
/// `scheduleConfigStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.

@ProviderFor(scheduleConfigStore)
final scheduleConfigStoreProvider = ScheduleConfigStoreProvider._();

/// The injection seam for the [ScheduleConfigStore] that S02/S03 read the
/// scheduling window config through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsScheduleConfigStore], while unit
/// tests override it with an in-memory fake via
/// `scheduleConfigStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.

final class ScheduleConfigStoreProvider
    extends
        $FunctionalProvider<
          ScheduleConfigStore,
          ScheduleConfigStore,
          ScheduleConfigStore
        >
    with $Provider<ScheduleConfigStore> {
  /// The injection seam for the [ScheduleConfigStore] that S02/S03 read the
  /// scheduling window config through.
  ///
  /// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
  /// the `shared_preferences`-backed [SharedPrefsScheduleConfigStore], while unit
  /// tests override it with an in-memory fake via
  /// `scheduleConfigStoreProvider.overrideWithValue(fake)` so no plugin is
  /// touched under the VM.
  ScheduleConfigStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scheduleConfigStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scheduleConfigStoreHash();

  @$internal
  @override
  $ProviderElement<ScheduleConfigStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ScheduleConfigStore create(Ref ref) {
    return scheduleConfigStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScheduleConfigStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ScheduleConfigStore>(value),
    );
  }
}

String _$scheduleConfigStoreHash() =>
    r'65db381a95054c769f6d6dda6f9ea16121f1e332';

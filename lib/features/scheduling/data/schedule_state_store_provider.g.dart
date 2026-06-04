// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schedule_state_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [ScheduleStateStore] that S02/S03 read and persist
/// the currently-planned prompt through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsScheduleStateStore], while unit
/// tests override it with an in-memory fake via
/// `scheduleStateStoreProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.

@ProviderFor(scheduleStateStore)
final scheduleStateStoreProvider = ScheduleStateStoreProvider._();

/// The injection seam for the [ScheduleStateStore] that S02/S03 read and persist
/// the currently-planned prompt through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsScheduleStateStore], while unit
/// tests override it with an in-memory fake via
/// `scheduleStateStoreProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.

final class ScheduleStateStoreProvider
    extends
        $FunctionalProvider<
          ScheduleStateStore,
          ScheduleStateStore,
          ScheduleStateStore
        >
    with $Provider<ScheduleStateStore> {
  /// The injection seam for the [ScheduleStateStore] that S02/S03 read and persist
  /// the currently-planned prompt through.
  ///
  /// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
  /// the `shared_preferences`-backed [SharedPrefsScheduleStateStore], while unit
  /// tests override it with an in-memory fake via
  /// `scheduleStateStoreProvider.overrideWithValue(fake)` so no plugin is touched
  /// under the VM.
  ScheduleStateStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scheduleStateStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scheduleStateStoreHash();

  @$internal
  @override
  $ProviderElement<ScheduleStateStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ScheduleStateStore create(Ref ref) {
    return scheduleStateStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScheduleStateStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ScheduleStateStore>(value),
    );
  }
}

String _$scheduleStateStoreHash() =>
    r'285f79abb4780d23d02538b29a06048f6ba950f1';

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [EntryRepository] the capture flow persists
/// through.
///
/// Mirrors `cameraPlatformProvider` (D009/MEM020): production resolves to the
/// real SAF adapter ([RealEntryRepository] over saf_util/saf_stream), reading
/// the picked tree through `pickedTreeStoreProvider`, while unit tests override
/// it with a `FakeEntryRepository` via
/// `entryRepositoryProvider.overrideWithValue(fake)` so no SAF/hardware is
/// touched under the VM. The contract is proven on the fake; this binding is
/// proven on-device at UAT (D006/MEM006).

@ProviderFor(entryRepository)
final entryRepositoryProvider = EntryRepositoryProvider._();

/// The injection seam for the [EntryRepository] the capture flow persists
/// through.
///
/// Mirrors `cameraPlatformProvider` (D009/MEM020): production resolves to the
/// real SAF adapter ([RealEntryRepository] over saf_util/saf_stream), reading
/// the picked tree through `pickedTreeStoreProvider`, while unit tests override
/// it with a `FakeEntryRepository` via
/// `entryRepositoryProvider.overrideWithValue(fake)` so no SAF/hardware is
/// touched under the VM. The contract is proven on the fake; this binding is
/// proven on-device at UAT (D006/MEM006).

final class EntryRepositoryProvider
    extends
        $FunctionalProvider<EntryRepository, EntryRepository, EntryRepository>
    with $Provider<EntryRepository> {
  /// The injection seam for the [EntryRepository] the capture flow persists
  /// through.
  ///
  /// Mirrors `cameraPlatformProvider` (D009/MEM020): production resolves to the
  /// real SAF adapter ([RealEntryRepository] over saf_util/saf_stream), reading
  /// the picked tree through `pickedTreeStoreProvider`, while unit tests override
  /// it with a `FakeEntryRepository` via
  /// `entryRepositoryProvider.overrideWithValue(fake)` so no SAF/hardware is
  /// touched under the VM. The contract is proven on the fake; this binding is
  /// proven on-device at UAT (D006/MEM006).
  EntryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entryRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entryRepositoryHash();

  @$internal
  @override
  $ProviderElement<EntryRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EntryRepository create(Ref ref) {
    return entryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EntryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EntryRepository>(value),
    );
  }
}

String _$entryRepositoryHash() => r'97b0857133a6f79fb3be2aa72ee6d15ac0436c8c';

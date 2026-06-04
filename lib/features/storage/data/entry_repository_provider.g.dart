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
/// Mirrors `cameraPlatformProvider` (D009/MEM020): production will resolve to
/// the real SAF adapter (landing in S02), while unit tests override it with a
/// `FakeEntryRepository` via `entryRepositoryProvider.overrideWithValue(fake)`
/// so no SAF/hardware is touched under the VM. Until S02 ships the adapter this
/// throws [UnimplementedError]; the contract is proven on the fake, not this
/// production binding.

@ProviderFor(entryRepository)
final entryRepositoryProvider = EntryRepositoryProvider._();

/// The injection seam for the [EntryRepository] the capture flow persists
/// through.
///
/// Mirrors `cameraPlatformProvider` (D009/MEM020): production will resolve to
/// the real SAF adapter (landing in S02), while unit tests override it with a
/// `FakeEntryRepository` via `entryRepositoryProvider.overrideWithValue(fake)`
/// so no SAF/hardware is touched under the VM. Until S02 ships the adapter this
/// throws [UnimplementedError]; the contract is proven on the fake, not this
/// production binding.

final class EntryRepositoryProvider
    extends
        $FunctionalProvider<EntryRepository, EntryRepository, EntryRepository>
    with $Provider<EntryRepository> {
  /// The injection seam for the [EntryRepository] the capture flow persists
  /// through.
  ///
  /// Mirrors `cameraPlatformProvider` (D009/MEM020): production will resolve to
  /// the real SAF adapter (landing in S02), while unit tests override it with a
  /// `FakeEntryRepository` via `entryRepositoryProvider.overrideWithValue(fake)`
  /// so no SAF/hardware is touched under the VM. Until S02 ships the adapter this
  /// throws [UnimplementedError]; the contract is proven on the fake, not this
  /// production binding.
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

String _$entryRepositoryHash() => r'abfcd00ec29cc86320d2da4c5ac4c916916784e6';

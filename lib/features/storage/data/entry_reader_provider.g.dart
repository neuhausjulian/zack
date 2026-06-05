// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_reader_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [EntryReader] the calendar (S03) and detail (S04)
/// views read persisted entries through.
///
/// Read-side sibling of `entryRepositoryProvider`: production resolves to the
/// real SAF adapter ([RealEntryReader] over saf_util/saf_stream), reading the
/// picked tree through `pickedTreeStoreProvider`, while unit tests override it
/// with a `FakeEntryReader` via
/// `entryReaderProvider.overrideWithValue(fake)` so no SAF/hardware is touched
/// under the VM. The contract is proven on the fake; this binding is proven
/// on-device at UAT (D006/MEM006).

@ProviderFor(entryReader)
final entryReaderProvider = EntryReaderProvider._();

/// The injection seam for the [EntryReader] the calendar (S03) and detail (S04)
/// views read persisted entries through.
///
/// Read-side sibling of `entryRepositoryProvider`: production resolves to the
/// real SAF adapter ([RealEntryReader] over saf_util/saf_stream), reading the
/// picked tree through `pickedTreeStoreProvider`, while unit tests override it
/// with a `FakeEntryReader` via
/// `entryReaderProvider.overrideWithValue(fake)` so no SAF/hardware is touched
/// under the VM. The contract is proven on the fake; this binding is proven
/// on-device at UAT (D006/MEM006).

final class EntryReaderProvider
    extends $FunctionalProvider<EntryReader, EntryReader, EntryReader>
    with $Provider<EntryReader> {
  /// The injection seam for the [EntryReader] the calendar (S03) and detail (S04)
  /// views read persisted entries through.
  ///
  /// Read-side sibling of `entryRepositoryProvider`: production resolves to the
  /// real SAF adapter ([RealEntryReader] over saf_util/saf_stream), reading the
  /// picked tree through `pickedTreeStoreProvider`, while unit tests override it
  /// with a `FakeEntryReader` via
  /// `entryReaderProvider.overrideWithValue(fake)` so no SAF/hardware is touched
  /// under the VM. The contract is proven on the fake; this binding is proven
  /// on-device at UAT (D006/MEM006).
  EntryReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entryReaderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entryReaderHash();

  @$internal
  @override
  $ProviderElement<EntryReader> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EntryReader create(Ref ref) {
    return entryReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EntryReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EntryReader>(value),
    );
  }
}

String _$entryReaderHash() => r'67a66aef619b93a150cb11beea74c2dbbdea45ec';

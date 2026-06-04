// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'picked_tree_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [PickedTreeStore] the SAF adapter persists the
/// picked tree URI through.
///
/// Mirrors `entryRepositoryProvider`/`cameraPlatformProvider` (D009/D016):
/// production resolves to the `shared_preferences`-backed
/// [SharedPrefsPickedTreeStore], while unit tests override it with an in-memory
/// fake via `pickedTreeStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.

@ProviderFor(pickedTreeStore)
final pickedTreeStoreProvider = PickedTreeStoreProvider._();

/// The injection seam for the [PickedTreeStore] the SAF adapter persists the
/// picked tree URI through.
///
/// Mirrors `entryRepositoryProvider`/`cameraPlatformProvider` (D009/D016):
/// production resolves to the `shared_preferences`-backed
/// [SharedPrefsPickedTreeStore], while unit tests override it with an in-memory
/// fake via `pickedTreeStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.

final class PickedTreeStoreProvider
    extends
        $FunctionalProvider<PickedTreeStore, PickedTreeStore, PickedTreeStore>
    with $Provider<PickedTreeStore> {
  /// The injection seam for the [PickedTreeStore] the SAF adapter persists the
  /// picked tree URI through.
  ///
  /// Mirrors `entryRepositoryProvider`/`cameraPlatformProvider` (D009/D016):
  /// production resolves to the `shared_preferences`-backed
  /// [SharedPrefsPickedTreeStore], while unit tests override it with an in-memory
  /// fake via `pickedTreeStoreProvider.overrideWithValue(fake)` so no plugin is
  /// touched under the VM.
  PickedTreeStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pickedTreeStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pickedTreeStoreHash();

  @$internal
  @override
  $ProviderElement<PickedTreeStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PickedTreeStore create(Ref ref) {
    return pickedTreeStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PickedTreeStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PickedTreeStore>(value),
    );
  }
}

String _$pickedTreeStoreHash() => r'49d969247099e4e9ee8bf56550bc659d45a63854';

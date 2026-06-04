// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saf_folder_picker_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [SafFolderPicker] the storage flow picks the SAF
/// tree through.
///
/// Mirrors `pickedTreeStoreProvider`/`cameraPlatformProvider` (D009/D016):
/// production resolves to the `saf_util`-backed [SafFolderPickerImpl], while
/// unit tests override it with an in-memory fake via
/// `safFolderPickerProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.

@ProviderFor(safFolderPicker)
final safFolderPickerProvider = SafFolderPickerProvider._();

/// The injection seam for the [SafFolderPicker] the storage flow picks the SAF
/// tree through.
///
/// Mirrors `pickedTreeStoreProvider`/`cameraPlatformProvider` (D009/D016):
/// production resolves to the `saf_util`-backed [SafFolderPickerImpl], while
/// unit tests override it with an in-memory fake via
/// `safFolderPickerProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.

final class SafFolderPickerProvider
    extends
        $FunctionalProvider<SafFolderPicker, SafFolderPicker, SafFolderPicker>
    with $Provider<SafFolderPicker> {
  /// The injection seam for the [SafFolderPicker] the storage flow picks the SAF
  /// tree through.
  ///
  /// Mirrors `pickedTreeStoreProvider`/`cameraPlatformProvider` (D009/D016):
  /// production resolves to the `saf_util`-backed [SafFolderPickerImpl], while
  /// unit tests override it with an in-memory fake via
  /// `safFolderPickerProvider.overrideWithValue(fake)` so no plugin is touched
  /// under the VM.
  SafFolderPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'safFolderPickerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$safFolderPickerHash();

  @$internal
  @override
  $ProviderElement<SafFolderPicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SafFolderPicker create(Ref ref) {
    return safFolderPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SafFolderPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SafFolderPicker>(value),
    );
  }
}

String _$safFolderPickerHash() => r'65b12a5d5c0cc30e61b37edb843053fff8aa4523';

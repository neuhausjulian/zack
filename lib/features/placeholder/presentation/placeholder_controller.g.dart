// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'placeholder_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Trivial provider that exercises the `riverpod_generator` codegen surface.
///
/// This is a bootstrap proof for S01/T02 — it confirms `build_runner` generates
/// `*.g.dart` for `@riverpod`. Real controllers arrive in later milestones.

@ProviderFor(placeholderController)
final placeholderControllerProvider = PlaceholderControllerProvider._();

/// Trivial provider that exercises the `riverpod_generator` codegen surface.
///
/// This is a bootstrap proof for S01/T02 — it confirms `build_runner` generates
/// `*.g.dart` for `@riverpod`. Real controllers arrive in later milestones.

final class PlaceholderControllerProvider
    extends
        $FunctionalProvider<
          PlaceholderState,
          PlaceholderState,
          PlaceholderState
        >
    with $Provider<PlaceholderState> {
  /// Trivial provider that exercises the `riverpod_generator` codegen surface.
  ///
  /// This is a bootstrap proof for S01/T02 — it confirms `build_runner` generates
  /// `*.g.dart` for `@riverpod`. Real controllers arrive in later milestones.
  PlaceholderControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placeholderControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placeholderControllerHash();

  @$internal
  @override
  $ProviderElement<PlaceholderState> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaceholderState create(Ref ref) {
    return placeholderController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaceholderState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaceholderState>(value),
    );
  }
}

String _$placeholderControllerHash() =>
    r'e0e8c954cb412bc966c23761a55b6f9fec181f53';

// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:zack/features/storage/domain/gps_fix.dart';

/// The app-level port the capture controller acquires a capture-time location
/// fix through on the geo-tag ON path.
///
/// This is a project-owned seam mirroring `CameraPlatform` (D009/D037): it
/// imports no plugin — only the domain [GpsFix] and `dart:async` — so the
/// controller and the plugin-free layers the seam-discipline test guards stay
/// free of any location API. Critically it adds ZERO play-services /
/// firebase to the release classpath (R009): geolocator and friends are
/// rejected, so the real adapter is a project-owned `android.location.*`
/// MethodChannel rather than a gms-backed plugin.
///
/// The real adapter (see `RealLocationSource`) is the SOLE holder of any
/// location API and translates native permission/no-provider failures into the
/// typed errors below — or into a `null` fix — at the adapter boundary, exactly
/// as `RealCameraPlatform` translates `CameraException` codes. The controller
/// therefore observes only typed outcomes and can soft-fall-back (null fix ->
/// write un-tagged bytes) without ever importing a plugin.
///
/// Single-method by design: the minimal acquire entrypoint, kept as a type (not
/// a top-level function) so a fake and the real adapter can each provide their
/// own implementation.
// ignore: one_member_abstracts
abstract interface class LocationSource {
  /// Returns the current best-effort location fix, or `null` when no fix is
  /// obtainable (no provider, timeout, or the device simply has no recent fix).
  ///
  /// Throws [LocationPermissionDenied] when location permission was refused for
  /// this attempt, or [LocationPermissionPermanentlyDenied] when it was refused
  /// with "don't ask again". A `null` return is NOT an error — it is the
  /// no-fix outcome the controller folds into the soft-fallback (un-tagged)
  /// write.
  Future<GpsFix?> currentFix();
}

/// Location permission was denied for this attempt.
///
/// The adapter throws this when the user refuses permission but may still be
/// re-prompted later. Plain Dart exception with no plugin import, mirroring
/// `CameraPermissionDenied`.
class LocationPermissionDenied implements Exception {
  /// Creates the denial error with an optional human-readable [message].
  const LocationPermissionDenied([this.message]);

  /// An optional description of the denial, surfaced in diagnostics.
  final String? message;

  @override
  String toString() =>
      'LocationPermissionDenied${message == null ? '' : ': $message'}';
}

/// Location permission was denied with "don't ask again".
///
/// The adapter throws this when the user must enable permission from system
/// settings before any fix can be acquired. Plain Dart exception with no plugin
/// import, mirroring `CameraPermissionPermanentlyDenied`.
class LocationPermissionPermanentlyDenied implements Exception {
  /// Creates the permanent-denial error with an optional human-readable
  /// [message].
  const LocationPermissionPermanentlyDenied([this.message]);

  /// An optional description of the denial, surfaced in diagnostics.
  final String? message;

  @override
  String toString() => 'LocationPermissionPermanentlyDenied'
      '${message == null ? '' : ': $message'}';
}

// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';

/// The app-level port the capture controller orchestrates to acquire images.
///
/// This is a project-owned seam (D009/MEM020), deliberately NOT the camera
/// plugin's own `CameraPlatform` type: it imports no plugin package, so the
/// controller stays plugin-free and the slice's two-real-files proof runs on a
/// fake with no hardware. A real adapter (later task) implements this interface
/// on top of the plugin and translates plugin `CameraException` codes into the
/// typed errors below at the adapter boundary.
///
/// Single-method by design: it is the minimal acquire entrypoint, deliberately
/// kept as a type (not a top-level function) so a fake and a real adapter can
/// each provide their own implementation.
// ignore: one_member_abstracts
abstract interface class CameraPlatform {
  /// Opens a session for the given [lens], returning a [CameraSession] ready to
  /// [CameraSession.capture].
  ///
  /// Throws [CameraPermissionDenied] when permission was refused for this
  /// attempt, or [CameraPermissionPermanentlyDenied] when it was refused with
  /// "don't ask again". On denial no session is produced and no file written.
  Future<CameraSession> open(CameraLens lens);
}

/// A single opened camera, capable of capturing one image and releasing itself.
///
/// Sessions are acquired one lens at a time so the controller can drive the
/// strict back→front acquire/capture/dispose ordering the slice contract
/// requires.
abstract interface class CameraSession {
  /// Captures one image, writes it to disk, and returns its file path.
  ///
  /// The returned path points at a non-empty file owned by the app.
  Future<String> capture();

  /// Builds the live camera preview widget for this open session.
  ///
  /// Returns an opaque [Widget] so the camera plugin's preview type never
  /// leaks past this seam (D009/MEM020/D011): the real adapter delegates to the
  /// plugin's `CameraController.buildPreview()`, while a fake returns a
  /// deterministic, hardware-free placeholder for VM widget tests. The capture
  /// screen renders this without importing `package:camera`.
  Widget buildPreview();

  /// Releases the underlying camera resource. Safe to call once per session.
  Future<void> dispose();
}

/// Camera permission was denied for this attempt.
///
/// The adapter throws this when the user refuses permission but may still be
/// re-prompted later; the controller maps it to
/// `MissedReason.permissionDenied`. Plain Dart exception with no plugin import.
class CameraPermissionDenied implements Exception {
  /// Creates the denial error with an optional human-readable [message].
  const CameraPermissionDenied([this.message]);

  /// An optional description of the denial, surfaced in diagnostics.
  final String? message;

  @override
  String toString() =>
      'CameraPermissionDenied${message == null ? '' : ': $message'}';
}

/// Camera permission was denied with "don't ask again".
///
/// The adapter throws this when the user must enable permission from system
/// settings before any capture can succeed; the controller maps it to
/// `MissedReason.permissionPermanentlyDenied`. Plain Dart exception with no
/// plugin import.
class CameraPermissionPermanentlyDenied implements Exception {
  /// Creates the permanent-denial error with an optional human-readable
  /// [message].
  const CameraPermissionPermanentlyDenied([this.message]);

  /// An optional description of the denial, surfaced in diagnostics.
  final String? message;

  @override
  String toString() => 'CameraPermissionPermanentlyDenied'
      '${message == null ? '' : ': $message'}';
}

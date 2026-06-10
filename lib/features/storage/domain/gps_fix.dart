// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// A single point-in-time location reading the geo-ON capture path embeds into
/// a saved photo's GPS EXIF.
///
/// Domain value object for the geo-tag "on" half (R009/MEM116): a plain,
/// immutable, plugin-free fix that the `LocationSource` port yields and
/// `embedGpsExif` consumes. Keeping it in the domain layer — with NO plugin or
/// `package:image` import — lets the controller thread a fix through the
/// persist path without pulling any location plugin onto the plugin-free layers
/// the seam-discipline test guards.
///
/// [accuracy] and [timestamp] are optional metadata a real provider may not
/// supply; only [latitude]/[longitude] are required to write the GPS tags.
class GpsFix {
  /// Creates a fix at [latitude]/[longitude] with optional [accuracy] (metres)
  /// and capture [timestamp].
  const GpsFix({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.timestamp,
  });

  /// Signed decimal degrees north of the equator (negative = southern).
  final double latitude;

  /// Signed decimal degrees east of the prime meridian (negative = western).
  final double longitude;

  /// Reported horizontal accuracy in metres, when the provider supplies it.
  final double? accuracy;

  /// When the fix was sampled, when the provider supplies it.
  final DateTime? timestamp;
}

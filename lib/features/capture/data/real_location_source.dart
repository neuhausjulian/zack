// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/services.dart';
import 'package:zack/features/capture/data/location_source.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

/// The production [LocationSource] adapter over a project-owned platform
/// channel backed by `android.location.*` (zero play-services / firebase,
/// R009/D037).
///
/// This is the ONLY Dart file permitted to import `package:flutter/services`
/// for the `de.bitstrange.zack/location` channel: it is the boundary where the
/// native reply map and `PlatformException` codes are translated into the seam
/// — [GpsFix], the typed permission errors, or a `null` no-fix — so the
/// controller and domain stay plugin-free.
///
/// Not exercised by VM unit tests — those override `locationSourceProvider`
/// with a `FakeLocationSource`. It is wired into production via that provider
/// and proven on-device at milestone UAT (D006/MEM006: analyze-only in CI, no
/// emulator), exactly like `RealCameraPlatform`.
class RealLocationSource implements LocationSource {
  /// Creates the production adapter. Stateless; one is constructed per app run.
  const RealLocationSource();

  /// The platform channel name; MUST match the channel registered in
  /// `MainActivity.kt`.
  static const MethodChannel _channel =
      MethodChannel('de.bitstrange.zack/location');

  @override
  Future<GpsFix?> currentFix() async {
    try {
      final result =
          await _channel.invokeMapMethod<String, Object?>('getCurrentFix');
      if (result == null) {
        // No reply payload: treat as no fix rather than an error.
        return null;
      }
      final lat = (result['lat'] as num?)?.toDouble();
      final lon = (result['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) {
        return null;
      }
      final accuracy = (result['accuracy'] as num?)?.toDouble();
      final timestampMs = (result['timestampMs'] as num?)?.toInt();
      return GpsFix(
        latitude: lat,
        longitude: lon,
        accuracy: accuracy,
        timestamp: timestampMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(timestampMs),
      );
    } on PlatformException catch (error) {
      // Translate native codes into the seam's typed errors / null at this
      // adapter boundary; the plugin-free controller never sees a raw
      // PlatformException.
      switch (error.code) {
        case 'PERMISSION_DENIED':
          throw LocationPermissionDenied(error.message);
        case 'PERMISSION_DENIED_PERMANENTLY':
          throw LocationPermissionPermanentlyDenied(error.message);
        case 'NO_FIX':
          return null;
      }
      rethrow;
    }
  }
}

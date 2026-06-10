// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:image/image.dart' as image;
import 'package:zack/features/storage/domain/entry_repository.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

/// Re-encodes [jpegBytes] with [fix]'s latitude/longitude written into the GPS
/// EXIF IFD, for the geo-tag "on" capture path (R009/MEM116).
///
/// The geo-ON guarantee is the inverse of `stripGpsExif`: with the toggle on, a
/// saved photo provably CARRIES GPS EXIF. This decodes, sets the four core GPS
/// tags (lat/lon + their N/S, E/W refs), and re-encodes.
///
/// `package:image` is confined to {geo_exif_strip.dart, jpeg_thumbnail.dart,
/// geo_exif_embed.dart} (D033/MEM093): those three data-layer files are the
/// only ones in the app permitted to import the codec (single-import
/// discipline, mirroring RealCameraPlatform under D009), so nothing else pulls
/// it in. The seam-discipline test now enforces this set statically.
///
/// GPS tags are set by their NUMERIC IFD tag id, never by name: in
/// `package:image` 4.x a name lookup routes through the main-IFD type table
/// where the GPS-numbered ids mistype and silently drop the value (MEM037).
/// Lat/lon are written as a degrees/minutes/seconds rational triplet — the
/// canonical GPS EXIF encoding the `exif` reader parses back.
///
/// Throws [GeoEmbedFailed] when the bytes do not decode as a JPEG, re-encode
/// fails, or produce empty output. The caller (CaptureController) treats this
/// as a soft failure and falls back to the un-tagged bytes (MEM116), so a
/// writer hiccup never strands the user's capture.
Uint8List embedGpsExif(Uint8List jpegBytes, GpsFix fix) {
  final image.Image? decoded;
  try {
    // decodeJpg throws an ImageException (not just null) on some malformed
    // input such as a missing Start-Of-Image marker (MEM037), so wrap it.
    decoded = image.decodeJpg(jpegBytes);
  } on Object catch (error) {
    throw GeoEmbedFailed('JPEG decode failed during GPS embed: $error');
  }
  if (decoded == null) {
    throw const GeoEmbedFailed('JPEG decode returned null during GPS embed');
  }

  final gps = decoded.exif.gpsIfd;
  // Set by numeric tag id with IfdValue objects directly (MEM037): assigning by
  // name would mistype these GPS-numbered tags and drop them silently.
  gps[0x1] = image.IfdValueAscii(fix.latitude >= 0 ? 'N' : 'S'); // GPSLatRef
  gps[0x2] = _dmsRational(fix.latitude.abs()); // GPSLatitude (deg/min/sec)
  gps[0x3] = image.IfdValueAscii(fix.longitude >= 0 ? 'E' : 'W'); // GPSLonRef
  gps[0x4] = _dmsRational(fix.longitude.abs()); // GPSLongitude (deg/min/sec)

  final Uint8List reencoded;
  try {
    reencoded = image.encodeJpg(decoded);
  } on Object catch (error) {
    throw GeoEmbedFailed('JPEG re-encode failed during GPS embed: $error');
  }
  if (reencoded.isEmpty) {
    throw const GeoEmbedFailed('JPEG re-encode produced empty bytes');
  }
  return reencoded;
}

/// Builds the canonical 3-component GPS rational for a non-negative decimal
/// [degrees] value: whole degrees, whole minutes, and seconds scaled by 100 to
/// retain two fractional digits of precision.
///
/// `Rational` itself is not exported from the `package:image` barrel, so the
/// minutes/seconds components are obtained by reusing the `value` lists of
/// throwaway single-rational IfdValues — staying entirely within the codec's
/// public API while still producing the deg/min/sec triplet GPS EXIF expects.
image.IfdValueRational _dmsRational(double degrees) {
  final deg = degrees.floor();
  final minutesFull = (degrees - deg) * 60;
  final min = minutesFull.floor();
  final secScaled = ((minutesFull - min) * 60 * 100).round();

  final triplet = image.IfdValueRational(deg, 1);
  triplet.value
    ..add(image.IfdValueRational(min, 1).value[0])
    ..add(image.IfdValueRational(secScaled, 100).value[0]);
  return triplet;
}

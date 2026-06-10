// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:image/image.dart' as image;
import 'package:zack/features/storage/domain/entry_repository.dart';

/// Re-encodes [jpegBytes] with all GPS EXIF metadata removed.
///
/// The geo-off guarantee (CONTEXT geo decision, R009) is that a saved photo
/// provably contains NO GPS EXIF. That must be ACTIVELY stripped -- the device
/// camera cannot be assumed never to embed location -- so this decodes, drops
/// the entire GPS IFD, and re-encodes rather than merely declining to add tags.
///
/// `package:image` is confined to {geo_exif_strip.dart, jpeg_thumbnail.dart,
/// geo_exif_embed.dart} (D033/MEM093): those three files are the only ones in
/// the app permitted to import the codec (single-plugin-import discipline,
/// mirroring RealCameraPlatform under D009), so nothing else pulls it in. The
/// seam-discipline test now enforces this set statically.
///
/// Throws [GeoStripFailed] when the bytes do not decode as a JPEG or re-encode
/// fails: the strip is a privacy guarantee, so a failure must be loud rather
/// than a silent passthrough that could leak a geotagged photo.
Uint8List stripGpsExif(Uint8List jpegBytes) {
  final image.Image? decoded;
  try {
    // decodeJpg returns null on some malformed input but throws an
    // ImageException on others (e.g. a missing Start-Of-Image marker), so
    // both paths must fail loudly as a GeoStripFailed, never a passthrough.
    decoded = image.decodeJpg(jpegBytes);
  } on Object catch (error) {
    throw GeoStripFailed('JPEG decode failed during GPS strip: $error');
  }
  if (decoded == null) {
    throw const GeoStripFailed('JPEG decode returned null during GPS strip');
  }

  // Remove the whole GPS sub-IFD from ifd0. The JPEG encoder only writes a GPS
  // block (and its 0x8825 pointer) when ifd0.sub contains 'gps', so dropping
  // the key here erases both -- a clear() on gpsIfd alone would leave an empty
  // sub the getter re-creates on access.
  decoded.exif.imageIfd.sub.directories.remove('gps');

  final Uint8List reencoded;
  try {
    reencoded = image.encodeJpg(decoded);
  } on Object catch (error) {
    throw GeoStripFailed('JPEG re-encode failed during GPS strip: $error');
  }
  if (reencoded.isEmpty) {
    throw const GeoStripFailed('JPEG re-encode produced empty bytes');
  }
  return reencoded;
}

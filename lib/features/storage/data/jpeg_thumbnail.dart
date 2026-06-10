// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:image/image.dart' as image;

/// Downscales [jpeg] so its LONGER edge is at most [maxEdge], preserving aspect
/// ratio, and re-encodes as a quality-80 JPEG for a calendar thumbnail.
///
/// A full-res frame per has-photo calendar cell is far too heavy (R012): the
/// calendar needs a small downscaled thumbnail it can decode and cache cheaply.
/// This crosses the thumbnail through a pure-Dart downscale (D032/D033) so the
/// resize is directly VM-provable without a device or a SAF round-trip.
///
/// This is a sanctioned `package:image` importer — the codec is confined to
/// {geo_exif_strip.dart, jpeg_thumbnail.dart, geo_exif_embed.dart}
/// (D033/MEM093) so nothing else pulls it in. Unlike `stripGpsExif` (a privacy
/// guarantee that must
/// fail LOUDLY), a thumbnail is cosmetic: every failure path here degrades to
/// a PASSTHROUGH of the original [jpeg] bytes rather than throwing. A bad
/// thumbnail must stay a quiet neutral cell, never an alarm surface — the
/// caller (and ultimately the calendar) treats a returned blob as best-effort.
///
/// Returns the ORIGINAL bytes unchanged when:
/// - decode returns null or throws (malformed input — cosmetic, so no rethrow);
/// - the image already fits within [maxEdge] on both axes (nothing to shrink);
/// - re-encode throws (encoder fault — degrade rather than crash the cell).
Uint8List downscaleJpegToThumbnail(Uint8List jpeg, {int maxEdge = 256}) {
  final image.Image? decoded;
  try {
    decoded = image.decodeJpg(jpeg);
  } on Object {
    // Malformed JPEG: a thumbnail is cosmetic, so degrade to passthrough rather
    // than throwing the way stripGpsExif (a privacy guarantee) does.
    return jpeg;
  }
  if (decoded == null) {
    return jpeg;
  }

  // Already small enough on both axes: nothing to shrink, so avoid a needless
  // re-encode (which would also re-compress at quality 80) and pass through.
  if (decoded.width <= maxEdge && decoded.height <= maxEdge) {
    return jpeg;
  }

  // Resize so the LONGER edge becomes maxEdge, preserving aspect ratio. Drive
  // copyResize from the single longer dimension and let it compute the other,
  // so an off-by-one in manual aspect math can't creep in.
  final resized = decoded.width >= decoded.height
      ? image.copyResize(decoded, width: maxEdge)
      : image.copyResize(decoded, height: maxEdge);

  try {
    return image.encodeJpg(resized, quality: 80);
  } on Object {
    // Encoder fault: degrade to the original bytes rather than crashing the
    // cell. The raw frame still decodes; it is just heavier than ideal.
    return jpeg;
  }
}

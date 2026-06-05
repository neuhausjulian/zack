// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:zack/features/storage/data/jpeg_thumbnail.dart';

void main() {
  // Builds a real [width]x[height] JPEG with a horizontal gradient, so the
  // re-decoded result carries genuine dimensions/content (a flat fill can encode
  // to a degenerate blob). Mirrors geo_exif_strip_test's image.encodeJpg idiom.
  Uint8List gradientJpeg(int width, int height) {
    final img = image.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final v = (x * 255 / (width - 1)).round();
        final b = (y * 255 / (height - 1)).round();
        img.setPixelRgb(x, y, v, 255 - v, b);
      }
    }
    return image.encodeJpg(img);
  }

  test('downscales so the longer edge is capped at maxEdge', () {
    // 64x48 landscape: longer edge is width (64). Cap at 32 -> width becomes
    // 32, height scales to ~24, longer edge <= 32.
    final source = gradientJpeg(64, 48);

    final thumb = downscaleJpegToThumbnail(source, maxEdge: 32);

    final decoded = image.decodeJpg(thumb);
    expect(decoded, isNotNull);
    final longer =
        decoded!.width > decoded.height ? decoded.width : decoded.height;
    expect(longer, lessThanOrEqualTo(32));
  });

  test('preserves aspect ratio within rounding', () {
    final source = gradientJpeg(64, 48); // 4:3 aspect
    final decodedSource = image.decodeJpg(source)!;
    final sourceAspect = decodedSource.width / decodedSource.height;

    final thumb = downscaleJpegToThumbnail(source, maxEdge: 32);
    final decoded = image.decodeJpg(thumb)!;
    final thumbAspect = decoded.width / decoded.height;

    // Allow a small tolerance: integer dimension rounding shifts the ratio
    // slightly at small sizes.
    expect((thumbAspect - sourceAspect).abs(), lessThan(0.1));
  });

  test('downscales a portrait source by its longer (height) edge', () {
    // 48x64 portrait: longer edge is height (64). Cap at 32 -> height becomes
    // 32, width scales to ~24.
    final source = gradientJpeg(48, 64);

    final thumb = downscaleJpegToThumbnail(source, maxEdge: 32);

    final decoded = image.decodeJpg(thumb)!;
    final longer =
        decoded.width > decoded.height ? decoded.width : decoded.height;
    expect(longer, lessThanOrEqualTo(32));
  });

  test('passes through unchanged when the source already fits maxEdge', () {
    // 16x16 already fits within a 32 cap on both axes: nothing to shrink, so
    // the exact original bytes are returned (no needless re-encode).
    final source = gradientJpeg(16, 16);

    final thumb = downscaleJpegToThumbnail(source, maxEdge: 32);

    expect(identical(thumb, source) || thumb == source, isTrue);
  });

  test('degrades malformed bytes to passthrough rather than throwing', () {
    // A thumbnail is cosmetic, not a privacy guarantee (contrast stripGpsExif):
    // malformed input must return the input bytes unchanged, never throw.
    final malformed = Uint8List.fromList(<int>[1, 2, 3]);

    final thumb = downscaleJpegToThumbnail(malformed, maxEdge: 32);

    expect(thumb, equals(malformed));
  });
}

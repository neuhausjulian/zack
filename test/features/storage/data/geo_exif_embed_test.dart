// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:exif/exif.dart' as exif;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:zack/features/storage/data/geo_exif_embed.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

void main() {
  // Counts EXIF tags that live in the GPS IFD. The exif package keys tags as
  // '<IFD> <TagName>', so GPS tags read as 'GPS GPSLatitude' etc.
  Future<int> gpsTagCount(Uint8List bytes) async {
    final tags = await exif.readExifFromBytes(bytes);
    return tags.keys.where((key) => key.startsWith('GPS')).length;
  }

  // Reads back a single GPS tag value (e.g. 'GPS GPSLatitudeRef') as a string,
  // or null when absent, so ref-sign assertions read straight from the exif
  // reader rather than the image-package's own IFD view.
  Future<String?> gpsTag(Uint8List bytes, String name) async {
    final tags = await exif.readExifFromBytes(bytes);
    return tags['GPS $name']?.printable;
  }

  // A plain quality-default JPEG with NO GPS EXIF, so the embed proof is
  // non-vacuous: there is no location until embedGpsExif writes one.
  Uint8List plainJpeg() => image.encodeJpg(image.Image(width: 8, height: 8));

  test('embedGpsExif writes readable GPS tags for a northern/eastern fix',
      () async {
    final original = plainJpeg();

    // Non-vacuous guard: the source carries no GPS before we embed.
    expect(
      await gpsTagCount(original),
      0,
      reason: 'fixture must start with no GPS EXIF for the embed proof to be '
          'real',
    );

    // Zurich: positive lat (north), positive lon (east).
    const fix = GpsFix(latitude: 47.3769, longitude: 8.5417);
    final embedded = embedGpsExif(original, fix);

    expect(
      await gpsTagCount(embedded),
      greaterThan(0),
      reason: 'embed must produce GPS EXIF readable by the exif package',
    );
    expect(await gpsTag(embedded, 'GPSLatitudeRef'), 'N');
    expect(await gpsTag(embedded, 'GPSLongitudeRef'), 'E');

    // The tagged output is still a valid, decodable JPEG.
    expect(image.decodeJpg(embedded), isNotNull);
  });

  test('embedGpsExif flips refs to S/W for a southern/western fix', () async {
    // Rio de Janeiro: negative lat (south), negative lon (west).
    const fix = GpsFix(latitude: -22.9068, longitude: -43.1729);
    final embedded = embedGpsExif(plainJpeg(), fix);

    expect(await gpsTag(embedded, 'GPSLatitudeRef'), 'S');
    expect(await gpsTag(embedded, 'GPSLongitudeRef'), 'W');
  });

  test('embedGpsExif throws GeoEmbedFailed on non-JPEG bytes', () {
    final notAJpeg = Uint8List.fromList(<int>[0, 1, 2, 3, 4, 5, 6, 7]);
    const fix = GpsFix(latitude: 1, longitude: 1);
    expect(
      () => embedGpsExif(notAJpeg, fix),
      throwsA(isA<GeoEmbedFailed>()),
    );
  });
}

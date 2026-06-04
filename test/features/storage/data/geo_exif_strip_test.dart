// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:exif/exif.dart' as exif;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:zack/features/storage/data/geo_exif_strip.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

void main() {
  // Counts EXIF tags that live in the GPS IFD. The exif package keys tags as
  // '<IFD> <TagName>', so GPS tags read as 'GPS GPSLatitude' etc.
  Future<int> gpsTagCount(Uint8List bytes) async {
    final tags = await exif.readExifFromBytes(bytes);
    return tags.keys.where((key) => key.startsWith('GPS')).length;
  }

  // Builds a small JPEG whose EXIF carries a populated GPS IFD (lat/long with
  // their refs), so the strip proof is non-vacuous: there is real GPS to drop.
  //
  // Tags are set as IfdValue objects keyed by their numeric GPS IFD tag IDs
  // (0x1..0x4). Setting by name routes through the codec's main-IFD type table,
  // which mistypes the GPS-numbered tags and silently drops them; assigning an
  // IfdValue directly bypasses that lookup so the values actually persist.
  Uint8List gpsBearingJpeg() {
    final img = image.Image(width: 8, height: 8);
    final gps = img.exif.gpsIfd;
    gps[0x1] = image.IfdValueAscii('N'); // GPSLatitudeRef
    gps[0x2] = image.IfdValueRational(47, 1); // GPSLatitude (degrees)
    gps[0x3] = image.IfdValueAscii('E'); // GPSLongitudeRef
    gps[0x4] = image.IfdValueRational(8, 1); // GPSLongitude (degrees)
    return image.encodeJpg(img);
  }

  test('stripGpsExif removes GPS tags from a GPS-bearing JPEG', () async {
    final original = gpsBearingJpeg();

    // Non-vacuous guard: the fixture must actually carry GPS before we strip.
    expect(
      await gpsTagCount(original),
      greaterThan(0),
      reason: 'fixture must contain GPS EXIF for the strip proof to be real',
    );

    final stripped = stripGpsExif(original);

    // The geo-off guarantee: zero GPS tags survive the strip.
    expect(await gpsTagCount(stripped), 0);

    // The stripped output is still a valid, decodable JPEG.
    expect(image.decodeJpg(stripped), isNotNull);
  });

  test('stripGpsExif throws GeoStripFailed on non-JPEG bytes', () {
    final notAJpeg = Uint8List.fromList(<int>[0, 1, 2, 3, 4, 5, 6, 7]);
    expect(() => stripGpsExif(notAJpeg), throwsA(isA<GeoStripFailed>()));
  });
}

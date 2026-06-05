// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'fake_entry_reader.dart';

/// Proves the S04 frame-byte read seam on the fakes (T01): [FakeEntryReader]
/// returns seeded bytes and null for an unseeded frame (the placeholder path),
/// and [ThrowingEntryReader] forces the read-byte and write failures the
/// detail view's placeholder and neutral save-failed states are proven against.
/// The real adapter's SAF leg is proven in real_entry_reader_test.dart / on
/// device at S05.
void main() {
  group('FakeEntryReader.readFrameBytes', () {
    test('returns seeded bytes for a seeded (dayFolder, fileName)', () async {
      final backBytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final reader = FakeEntryReader(
        const <String, Map<String, dynamic>>{'2026-06-04': <String, dynamic>{}},
        frameBytes: <String, Map<String, Uint8List>>{
          '2026-06-04': <String, Uint8List>{
            '2026-06-04_08-00-00_+0000_back.jpg': backBytes,
          },
        },
      );

      final bytes = await reader.readFrameBytes(
        '2026-06-04',
        '2026-06-04_08-00-00_+0000_back.jpg',
      );

      expect(bytes, equals(backBytes));
    });

    test('returns null for an unseeded fileName (placeholder path)', () async {
      final reader = FakeEntryReader(
        const <String, Map<String, dynamic>>{'2026-06-04': <String, dynamic>{}},
        frameBytes: <String, Map<String, Uint8List>>{
          '2026-06-04': <String, Uint8List>{
            '2026-06-04_08-00-00_+0000_back.jpg':
                Uint8List.fromList(<int>[1, 2, 3]),
          },
        },
      );

      // A frame name that was never seeded reads back null — the missing-frame
      // placeholder path, distinct from a forced read failure below.
      final missing = await reader.readFrameBytes(
        '2026-06-04',
        '2026-06-04_08-00-00_+0000_front.jpg',
      );

      expect(missing, isNull);
    });

    test('returns null when the day folder has no seeded frames', () async {
      final reader = FakeEntryReader(
        const <String, Map<String, dynamic>>{'2026-06-04': <String, dynamic>{}},
      );

      final bytes = await reader.readFrameBytes(
        '2026-06-04',
        '2026-06-04_08-00-00_+0000_back.jpg',
      );

      expect(bytes, isNull);
    });
  });

  group('ThrowingEntryReader', () {
    test('readFrameBytes throws when throwOnReadBytes is set', () async {
      final reader = ThrowingEntryReader(
        FakeEntryReader(
          const <String, Map<String, dynamic>>{
            '2026-06-04': <String, dynamic>{},
          },
        ),
        throwOnReadBytes: true,
      );

      await expectLater(
        reader.readFrameBytes(
          '2026-06-04',
          '2026-06-04_08-00-00_+0000_back.jpg',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('writeNoteForDay throws when throwOnWrite is set', () async {
      final reader = ThrowingEntryReader(
        FakeEntryReader(
          const <String, Map<String, dynamic>>{
            '2026-06-04': <String, dynamic>{},
          },
        ),
        throwOnWrite: true,
      );

      await expectLater(
        reader.writeNoteForDay('2026-06-04', 'a note'),
        throwsA(isA<StateError>()),
      );
    });

    test('delegates readFrameBytes to inner when not forced', () async {
      final seeded = Uint8List.fromList(<int>[9, 9, 9]);
      final reader = ThrowingEntryReader(
        FakeEntryReader(
          const <String, Map<String, dynamic>>{
            '2026-06-04': <String, dynamic>{},
          },
          frameBytes: <String, Map<String, Uint8List>>{
            '2026-06-04': <String, Uint8List>{
              '2026-06-04_08-00-00_+0000_back.jpg': seeded,
            },
          },
        ),
      );

      final bytes = await reader.readFrameBytes(
        '2026-06-04',
        '2026-06-04_08-00-00_+0000_back.jpg',
      );

      expect(bytes, equals(seeded));
    });
  });
}

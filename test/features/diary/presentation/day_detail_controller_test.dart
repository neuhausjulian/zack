// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/diary/presentation/day_detail_controller.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

import '../../storage/data/fake_entry_reader.dart';

/// Proves the S04 per-day detail fan-out (T02): over a [FakeEntryReader] seeded
/// with frame bytes, `dayDetail` resolves a [DayDetailView] carrying each
/// lens's real bytes (by [CameraLens]) and the day's note; a no-photo day
/// resolves with null bytes and its neutral state; and a has-photo day with
/// only one lens's bytes seeded leaves the other lens null — the missing-frame
/// placeholder path surfaced as inspectable view-model state, not a throw.
void main() {
  // A fixed UTC capture instant: entryFileName renders its offset token as
  // `_0000`, so the frame file names are deterministic and the seeded
  // frameBytes keys match what entryJsonFromRecord wrote into the entry.json.
  final startedAt = DateTime.utc(2026, 6, 4, 8);
  const dayFolder = '2026-06-04';

  final backFile = entryFileName(startedAt, CameraLens.back);
  final frontFile = entryFileName(startedAt, CameraLens.front);

  /// A has-photo capture record for [dayFolder] (back first, then front),
  /// sharing [startedAt] so both frames' file names share its prefix.
  CaptureRecord hasPhotoRecord() => CaptureRecord(
        captureId: 'cap-1',
        startedAt: startedAt,
        frames: <CapturedFrame>[
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/back.jpg',
            capturedAt: startedAt,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/front.jpg',
            capturedAt: startedAt,
          ),
        ],
      );

  /// A ProviderContainer with [entryReaderProvider] overridden to [reader],
  /// disposed on teardown.
  ProviderContainer containerWith(EntryReader reader) {
    final container = ProviderContainer(
      overrides: [entryReaderProvider.overrideWithValue(reader)],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Resolves the [dayDetailProvider] family for [dayFolder] over [reader] and
  /// returns the SINGLE pair it produced (asserting exactly one), for the
  /// single-pair cases.
  Future<DayDetailView> resolveSingle(
    EntryReader reader,
    String dayFolder,
  ) async {
    final views =
        await containerWith(reader).read(dayDetailProvider(dayFolder).future);
    expect(views, hasLength(1));
    return views.single;
  }

  group('dayDetail', () {
    test('has-photo day resolves both lens bytes and the note', () async {
      final backBytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final frontBytes = Uint8List.fromList(<int>[5, 6, 7, 8]);
      // Seed the day's entry.json with a note already written so dayDetail
      // reads it back through entryJsonNote.
      final rawWithNote =
          entryJsonWithNote(fakeHasPhotoDay(hasPhotoRecord()), 'morning light');

      final fake = FakeEntryReader(
        <String, Map<String, dynamic>>{dayFolder: rawWithNote},
        frameBytes: <String, Map<String, Uint8List>>{
          dayFolder: <String, Uint8List>{
            backFile: backBytes,
            frontFile: frontBytes,
          },
        },
      );

      final view = await resolveSingle(fake, dayFolder);

      expect(view.entry.state, DayState.hasPhoto);
      expect(view.backBytes, equals(backBytes));
      expect(view.frontBytes, equals(frontBytes));
      expect(view.note, 'morning light');
      // The pair carries its own marker name for per-pair note addressing.
      expect(view.entryFile, isNotEmpty);
    });

    test('no-photo day resolves with null bytes and the neutral state',
        () async {
      final fake = FakeEntryReader(
        <String, Map<String, dynamic>>{
          dayFolder: fakeNoPhotoDay(startedAt),
        },
      );

      final view = await resolveSingle(fake, dayFolder);

      // No flip-card: both lens slots null, only the neutral panel + note
      // editor render. A no-photo day has no note written yet.
      expect(view.entry.state, DayState.noPhoto);
      expect(view.backBytes, isNull);
      expect(view.frontBytes, isNull);
      expect(view.note, isNull);
    });

    test('has-photo day with one lens unseeded leaves the other lens null',
        () async {
      final backBytes = Uint8List.fromList(<int>[9, 9, 9]);
      // Seed ONLY the back frame; the front frame is never seeded, so
      // readFrameBytes returns null for it — the missing-frame placeholder.
      final fake = FakeEntryReader(
        <String, Map<String, dynamic>>{
          dayFolder: fakeHasPhotoDay(hasPhotoRecord()),
        },
        frameBytes: <String, Map<String, Uint8List>>{
          dayFolder: <String, Uint8List>{backFile: backBytes},
        },
      );

      final view = await resolveSingle(fake, dayFolder);

      expect(view.entry.state, DayState.hasPhoto);
      expect(view.backBytes, equals(backBytes));
      // The unseeded front frame surfaces as null bytes (placeholder), not a
      // throw — the day still resolves.
      expect(view.frontBytes, isNull);
    });

    test(
        'a multi-pair day resolves ALL pairs newest-first, each with its own '
        'bytes, note, and marker', () async {
      // Two captures on one day: 09:00 and 16:00, each a real pair. Each gets
      // its own frame bytes and its own note; dayDetail returns both pairs.
      final early = CaptureRecord(
        captureId: 'cap-09',
        startedAt: DateTime.utc(2026, 6, 4, 9),
        frames: <CapturedFrame>[
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/e-back.jpg',
            capturedAt: DateTime.utc(2026, 6, 4, 9),
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/e-front.jpg',
            capturedAt: DateTime.utc(2026, 6, 4, 9),
          ),
        ],
      );
      final late = CaptureRecord(
        captureId: 'cap-16',
        startedAt: DateTime.utc(2026, 6, 4, 16),
        frames: <CapturedFrame>[
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/l-back.jpg',
            capturedAt: DateTime.utc(2026, 6, 4, 16),
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/l-front.jpg',
            capturedAt: DateTime.utc(2026, 6, 4, 16),
          ),
        ],
      );
      final earlyName = entryJsonFileName(early.startedAt);
      final lateName = entryJsonFileName(late.startedAt);
      final earlyBack = entryFileName(early.startedAt, CameraLens.back);
      final lateBack = entryFileName(late.startedAt, CameraLens.back);
      final earlyBackBytes = Uint8List.fromList(<int>[1, 1]);
      final lateBackBytes = Uint8List.fromList(<int>[2, 2]);

      final fake = FakeEntryReader(
        const <String, Map<String, dynamic>>{},
        pairs: <String, List<FakePair>>{
          dayFolder: <FakePair>[
            FakePair(
              earlyName,
              entryJsonWithNote(fakeHasPhotoDay(early), 'early note'),
            ),
            FakePair(lateName, fakeHasPhotoDay(late)),
          ],
        },
        frameBytes: <String, Map<String, Uint8List>>{
          dayFolder: <String, Uint8List>{
            earlyBack: earlyBackBytes,
            lateBack: lateBackBytes,
          },
        },
      );

      final views =
          await containerWith(fake).read(dayDetailProvider(dayFolder).future);

      expect(views, hasLength(2));
      // Newest-first: 16:00 then 09:00.
      expect(views[0].entry.entry!.captureId, 'cap-16');
      expect(views[0].entryFile, lateName);
      expect(views[0].backBytes, equals(lateBackBytes));
      expect(views[0].note, isNull);
      expect(views[1].entry.entry!.captureId, 'cap-09');
      expect(views[1].entryFile, earlyName);
      expect(views[1].backBytes, equals(earlyBackBytes));
      expect(views[1].note, 'early note');
    });

    test('a day with no parseable pair resolves to an empty list', () async {
      // A corrupt-only day: readEntriesForDay skips the corrupt marker, so the
      // detail provider yields no pairs (the screen shows a single neutral
      // panel with no note editor).
      final fake = FakeEntryReader(<String, Map<String, dynamic>>{
        dayFolder: corruptEntryJson,
      });

      final views =
          await containerWith(fake).read(dayDetailProvider(dayFolder).future);
      expect(views, isEmpty);
    });
  });
}

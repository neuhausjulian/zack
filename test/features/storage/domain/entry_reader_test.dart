// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

import '../data/fake_entry_reader.dart';

void main() {
  CaptureRecord recordAt(DateTime startedAt, {String? note}) => CaptureRecord(
        captureId: 'cap-${startedAt.toIso8601String()}',
        startedAt: startedAt,
        frames: [
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/raw-back.jpg',
            capturedAt: startedAt,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/raw-front.jpg',
            capturedAt: startedAt.add(const Duration(seconds: 1)),
          ),
        ],
      );

  group('classifyDayState (focused unit check)', () {
    test('null -> unknown', () {
      expect(classifyDayState(null), DayState.unknown);
    });

    test('non-empty frames -> hasPhoto', () {
      final parsed = entryJsonParse(
        entryJsonFromRecord(recordAt(DateTime.utc(2026, 6, 4))),
      );
      expect(classifyDayState(parsed), DayState.hasPhoto);
    });

    test('empty frames + missed -> unanswered', () {
      final parsed = entryJsonParse(entryJsonMissed(DateTime.utc(2026, 6, 4)));
      expect(classifyDayState(parsed), DayState.unanswered);
    });

    test('empty frames + not missed -> noPhoto', () {
      final parsed =
          entryJsonParse(fakeNoPhotoDay(DateTime.utc(2026, 6, 4)));
      expect(classifyDayState(parsed), DayState.noPhoto);
    });
  });

  group('FakeEntryReader.listDays', () {
    test('(a) returns folders in ascending chronological order', () async {
      final reader = FakeEntryReader({
        '2026-06-03': fakeHasPhotoDay(recordAt(DateTime.utc(2026, 6, 3))),
        '2026-06-01': fakeHasPhotoDay(recordAt(DateTime.utc(2026, 6, 1, 9))),
        '2026-06-02': fakeUnansweredDay(DateTime.utc(2026, 6, 2)),
      });

      expect(
        await reader.listDays(),
        ['2026-06-01', '2026-06-02', '2026-06-03'],
      );
    });
  });

  group('FakeEntryReader.readEntryForDay', () {
    test('(b) has-photo fixture yields hasPhoto with round-tripping frames '
        'and a readable note slot', () async {
      final startedAt = DateTime.utc(2026, 6, 4, 8, 30);
      final reader = FakeEntryReader({
        '2026-06-04': fakeHasPhotoDay(recordAt(startedAt)),
      });

      final day = await reader.readEntryForDay('2026-06-04');

      expect(day.dayFolder, '2026-06-04');
      expect(day.state, DayState.hasPhoto);
      expect(day.entry, isNotNull);

      final entry = day.entry!;
      expect(entry.frames, hasLength(2));
      // back then front, by contract.
      expect(entry.frames[0].lens, CameraLens.back);
      expect(entry.frames[0].file, entryFileName(startedAt, CameraLens.back));
      expect(entry.frames[0].capturedAt, startedAt);
      expect(entry.frames[1].lens, CameraLens.front);
      expect(entry.frames[1].file, entryFileName(startedAt, CameraLens.front));
      expect(
        entry.frames[1].capturedAt,
        startedAt.add(const Duration(seconds: 1)),
      );
      // The reserved note slot is readable (null until a note is written).
      expect(entryJsonNote(entry), isNull);
    });

    test('(c) missed fixture yields unanswered', () async {
      final reader = FakeEntryReader({
        '2026-06-05': fakeUnansweredDay(DateTime.utc(2026, 6, 5, 9)),
      });

      final day = await reader.readEntryForDay('2026-06-05');
      expect(day.state, DayState.unanswered);
      expect(day.entry, isNotNull);
      expect(day.entry!.frames, isEmpty);
      expect(day.entry!.missed, isTrue);
    });

    test('(d) empty-frames, missed-absent fixture yields noPhoto', () async {
      final reader = FakeEntryReader({
        '2026-06-06': fakeNoPhotoDay(DateTime.utc(2026, 6, 6, 7)),
      });

      final day = await reader.readEntryForDay('2026-06-06');
      expect(day.state, DayState.noPhoto);
      expect(day.entry, isNotNull);
      expect(day.entry!.frames, isEmpty);
      expect(day.entry!.missed, isFalse);
    });

    test('(e) corrupt entry.json (bad lens token) yields unknown with null '
        'entry and does not throw', () async {
      final reader = FakeEntryReader({
        '2026-06-07': fakeCorruptByBadLensDay(DateTime.utc(2026, 6, 7)),
      });

      final day = await reader.readEntryForDay('2026-06-07');
      expect(day.state, DayState.unknown);
      expect(day.entry, isNull);
    });

    test('(e) corrupt sentinel fixture yields unknown with null entry',
        () async {
      final reader = FakeEntryReader({
        '2026-06-07': corruptEntryJson,
      });

      final day = await reader.readEntryForDay('2026-06-07');
      expect(day.state, DayState.unknown);
      expect(day.entry, isNull);
    });

    test('unknown (never-listed) folder throws StateError', () async {
      final reader = FakeEntryReader({
        '2026-06-04': fakeHasPhotoDay(recordAt(DateTime.utc(2026, 6, 4))),
      });

      expect(
        () => reader.readEntryForDay('2099-01-01'),
        throwsStateError,
      );
    });
  });

  group('corrupt isolation across a multi-day list', () {
    test('(f) one corrupt day among valid days still lists every day and '
        'each valid day classifies correctly', () async {
      final reader = FakeEntryReader({
        '2026-06-01': fakeHasPhotoDay(recordAt(DateTime.utc(2026, 6, 1, 9))),
        '2026-06-02': fakeCorruptByBadLensDay(DateTime.utc(2026, 6, 2)),
        '2026-06-03': fakeUnansweredDay(DateTime.utc(2026, 6, 3)),
        '2026-06-04': fakeNoPhotoDay(DateTime.utc(2026, 6, 4)),
      });

      // The list is unaffected by the corrupt day.
      final days = await reader.listDays();
      expect(days, ['2026-06-01', '2026-06-02', '2026-06-03', '2026-06-04']);

      // Reading every day in turn never throws; the corrupt day isolates to
      // unknown while the valid days classify normally.
      final states = <String, DayState>{};
      for (final d in days) {
        states[d] = (await reader.readEntryForDay(d)).state;
      }

      expect(states, {
        '2026-06-01': DayState.hasPhoto,
        '2026-06-02': DayState.unknown,
        '2026-06-03': DayState.unanswered,
        '2026-06-04': DayState.noPhoto,
      });
    });
  });
}

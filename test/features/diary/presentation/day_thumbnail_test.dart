// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/diary/presentation/thumbnail_controller.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

import '../../storage/data/fake_entry_reader.dart';

/// Proves the S05 perf seam (T03): `dayThumbnail` reads the day's back-lens
/// thumbnail through the [entryReaderProvider] seam on a cache MISS and writes
/// it into the shared [thumbnailCacheProvider]; a second read of the same day
/// is served from the cache, SKIPPING the seam; and a non-has-photo day
/// resolves to null and is never cached. The shared cache's `contains`/`length`
/// make the hit-vs-fresh-read distinction directly assertable from the
/// container.
void main() {
  // A fixed UTC capture instant so entryFileName renders a deterministic
  // `_0000` offset token and the seeded frameBytes keys match the back frame
  // name entryJsonFromRecord wrote into the entry.json.
  final startedAt = DateTime.utc(2026, 6, 4, 8);
  const photoDay = '2026-06-04';
  const noPhotoDay = '2026-06-05';

  final backFile = entryFileName(startedAt, CameraLens.back);

  /// A has-photo capture record (back first, then front) sharing [startedAt].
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
  /// disposed on teardown. The thumbnailCacheProvider is NOT overridden — its
  /// single keepAlive instance is read back from the same container to inspect
  /// hit/eviction state.
  ProviderContainer containerWith(EntryReader reader) {
    final container = ProviderContainer(
      overrides: [entryReaderProvider.overrideWithValue(reader)],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('dayThumbnail', () {
    test('miss reads the back-frame thumbnail through the seam, then caches it',
        () async {
      final thumb = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final fake = FakeEntryReader(
        <String, Map<String, dynamic>>{
          photoDay: fakeHasPhotoDay(hasPhotoRecord()),
        },
        frameBytes: <String, Map<String, Uint8List>>{
          photoDay: <String, Uint8List>{backFile: thumb},
        },
      );
      final container = containerWith(fake);

      final bytes = await container.read(dayThumbnailProvider(photoDay).future);

      // The fake passes the seeded frame bytes through unchanged (no real
      // downscale on VM fixtures), so dayThumbnail returns exactly them.
      expect(bytes, equals(thumb));

      // The shared cache now holds this day's bytes — proving the miss path
      // populated it.
      final cache = container.read(thumbnailCacheProvider);
      expect(cache.contains(photoDay), isTrue);
      expect(cache.length, 1);
    });

    test('a non-has-photo day resolves to null and is not cached', () async {
      final fake = FakeEntryReader(
        <String, Map<String, dynamic>>{
          noPhotoDay: fakeNoPhotoDay(startedAt),
        },
      );
      final container = containerWith(fake);

      final bytes =
          await container.read(dayThumbnailProvider(noPhotoDay).future);

      // No back frame to thumbnail -> null, and nothing memoized in the cache.
      expect(bytes, isNull);
      final cache = container.read(thumbnailCacheProvider);
      expect(cache.contains(noPhotoDay), isFalse);
      expect(cache.length, 0);
    });

    test('a second read of the same day is served from cache, not the seam',
        () async {
      final thumb = Uint8List.fromList(<int>[9, 9, 9]);
      // A counting reader: each readThumbnailBytes call increments the counter,
      // so a cache hit (which must NOT touch the seam) leaves the count
      // unchanged on the second read.
      final fake = _CountingThumbnailReader(
        FakeEntryReader(
          <String, Map<String, dynamic>>{
            photoDay: fakeHasPhotoDay(hasPhotoRecord()),
          },
          frameBytes: <String, Map<String, Uint8List>>{
            photoDay: <String, Uint8List>{backFile: thumb},
          },
        ),
      );
      final container = containerWith(fake);

      // First read is a miss -> hits the seam once and caches.
      final first =
          await container.read(dayThumbnailProvider(photoDay).future);
      expect(first, equals(thumb));
      expect(fake.thumbnailReadCount, 1);

      // Invalidate the family future so a second resolution re-runs the
      // provider body (rather than returning the memoized future). The body
      // must now find the bytes in the shared cache and short-circuit before
      // the seam.
      container.invalidate(dayThumbnailProvider(photoDay));
      final second =
          await container.read(dayThumbnailProvider(photoDay).future);

      expect(second, equals(thumb));
      // The seam was NOT touched again: the cache hit served the bytes.
      expect(fake.thumbnailReadCount, 1);
    });
  });
}

/// A [FakeEntryReader] wrapper that counts [readThumbnailBytes] calls so a test
/// can prove a cache hit short-circuits before the seam.
///
/// Delegates the full read/list contract to [inner]; only [readThumbnailBytes]
/// is instrumented (the one seam leg `dayThumbnail` consults on a miss).
class _CountingThumbnailReader implements EntryReader {
  _CountingThumbnailReader(this.inner);

  final FakeEntryReader inner;

  /// How many times [readThumbnailBytes] has been called — stays 1 across two
  /// reads of a cached day, proving the hit path skips the seam.
  int thumbnailReadCount = 0;

  @override
  Future<List<String>> listDays() => inner.listDays();

  @override
  Future<DayEntry> readEntryForDay(String dayFolder) =>
      inner.readEntryForDay(dayFolder);

  @override
  Future<List<DayEntry>> readEntriesForDay(String dayFolder) =>
      inner.readEntriesForDay(dayFolder);

  @override
  Future<void> writeNoteForDay(String dayFolder, String note) =>
      inner.writeNoteForDay(dayFolder, note);

  @override
  Future<void> writeNoteForCapture(
    String dayFolder,
    String entryFile,
    String note,
  ) =>
      inner.writeNoteForCapture(dayFolder, entryFile, note);

  @override
  Future<void> deleteEntry(String dayFolder, String entryFile) =>
      inner.deleteEntry(dayFolder, entryFile);

  @override
  Future<Uint8List?> readFrameBytes(String dayFolder, String fileName) =>
      inner.readFrameBytes(dayFolder, fileName);

  @override
  Future<Uint8List?> readThumbnailBytes(
    String dayFolder,
    String fileName, {
    int maxEdge = 256,
  }) {
    thumbnailReadCount++;
    return inner.readThumbnailBytes(dayFolder, fileName, maxEdge: maxEdge);
  }
}

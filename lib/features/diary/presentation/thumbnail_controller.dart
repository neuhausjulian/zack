// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/diary/data/thumbnail_cache.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

part 'thumbnail_controller.g.dart';

/// The single, page-change-surviving [ThumbnailCache] the has-photo calendar
/// cells share.
///
/// `keepAlive: true` so the one bounded LRU instance persists across PageView
/// month swipes rather than being torn down and rebuilt per page — otherwise
/// every swipe back to a month would re-read and re-downscale its thumbnails
/// through the seam, defeating the cache. The bytes-LRU bound (R012/D034) keeps
/// this single instance from growing without limit over a many-day tree.
///
/// Distinct from the Riverpod provider cache that memoizes each
/// [dayThumbnail] *future* per key: that bounds nothing, this bounds the actual
/// decoded [Uint8List] payloads. The two layers are deliberately separate
/// (D034); neither subsumes the other.
@Riverpod(keepAlive: true)
ThumbnailCache thumbnailCache(Ref ref) => ThumbnailCache();

/// Resolves the has-photo cell's downscaled thumbnail bytes for [dayFolder],
/// served from the shared [thumbnailCacheProvider] on a hit and read through
/// the [entryReaderProvider] seam on a miss.
///
/// The perf seam between the calendar cell and the cache+reader (R012): it does
/// NOT touch the proven S03 `calendarMonth` fan-out — the month grid still
/// resolves day *states* through that family, while a has-photo cell separately
/// watches this family for its thumbnail. Keyed by [dayFolder] so Riverpod
/// caches the resolved future per day and the bytes-LRU bounds memory.
///
/// Resolution:
/// - cache hit ([ThumbnailCache.get] non-null) returns the cached bytes
///   immediately, skipping the seam (and promoting the entry to MRU);
/// - on a miss, [EntryReader.readEntryForDay] resolves the day; a non-has-photo
///   day (no back frame) returns null and is NOT cached (nothing to memoize);
/// - otherwise [EntryReader.readThumbnailBytes] reads the first back-lens
///   frame's downscaled bytes, and non-null bytes are cached before returning.
///
/// Surfaces as an inspectable AsyncValue per day: loading -> placeholder,
/// data(null) / error -> the same neutral grey placeholder (R010 tone), never
/// an alarm cell. The reader already degrades a missing/undecodable thumbnail to
/// null rather than throwing, so the common missing-thumbnail case lands as
/// `data(null)`.
@riverpod
Future<Uint8List?> dayThumbnail(Ref ref, String dayFolder) async {
  final reader = ref.watch(entryReaderProvider);
  final cache = ref.watch(thumbnailCacheProvider);

  // Hit: serve the cached bytes and skip the seam entirely (get() promotes the
  // entry to most-recently-used so it survives the next eviction).
  final cached = cache.get(dayFolder);
  if (cached != null) {
    return cached;
  }

  // Miss: resolve the day and find its back-lens frame. A non-has-photo day
  // (or a has-photo day with no back frame) has no thumbnail to render — return
  // null without caching, so nothing is memoized for a cell that draws neutral.
  final entry = await reader.readEntryForDay(dayFolder);
  final backFrame = _firstBackFrame(entry);
  if (backFrame == null) {
    return null;
  }

  // Read the downscaled bytes through the seam. The reader degrades a
  // missing/unreadable/undecodable frame to null (a quiet neutral cell), so only
  // a successful read populates the cache.
  final bytes = await reader.readThumbnailBytes(dayFolder, backFrame.file);
  if (bytes == null) {
    return null;
  }

  cache.put(dayFolder, bytes);
  return bytes;
}

/// The first back-lens frame of [entry], or null when [entry] is not a parsed
/// has-photo day or carries no back frame.
///
/// A non-has-photo day ([DayState.noPhoto] / unanswered / unknown) has a null or
/// empty-frames entry, so there is nothing to thumbnail. A has-photo day always
/// has non-empty frames; this selects the back lens specifically because the
/// cell renders the back-camera (scene) frame, not the front selfie.
EntryJsonFrame? _firstBackFrame(DayEntry entry) {
  if (entry.state != DayState.hasPhoto) {
    return null;
  }
  // hasPhoto implies a parsed entry with non-empty frames (classifyDayState).
  for (final frame in entry.entry!.frames) {
    if (frame.lens == CameraLens.back) {
      return frame;
    }
  }
  return null;
}

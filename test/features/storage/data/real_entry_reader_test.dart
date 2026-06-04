// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
// Transitive via saf_util/saf_stream; used only in this VM test to disable the
// platform-interface token guard.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_stream/saf_stream_platform_interface.dart';
import 'package:saf_util/saf_util.dart';
import 'package:saf_util/saf_util_platform_interface.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/storage/data/real_entry_reader.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

import 'fake_entry_reader.dart';
import 'fake_picked_tree_store.dart';

/// A VM-installable [SafUtilPlatform]. `MockPlatformInterfaceMixin` disables
/// the platform-interface token guard, so a test can set this as
/// `SafUtilPlatform.instance` and a real `SafUtil()` handle will delegate every
/// call here. Only the methods `RealEntryReader.listDays` exercises are
/// overridden; everything else inherits the base UnimplementedError, which
/// surfaces loudly if the adapter starts calling an unmocked method.
class _FakeSafUtilPlatform extends SafUtilPlatform
    with MockPlatformInterfaceMixin {
  /// Children the fake `list()` returns for any uri; a test seeds this.
  /// `readEntryForDay` lists the resolved day-dir uri, so a per-day test seeds
  /// the markers it expects here.
  List<SafDocumentFile> listResult = const <SafDocumentFile>[];

  /// What `child(treeUri, [name])` resolves to. When null, the adapter treats
  /// the day folder as never-listed and throws StateError. A per-day test seeds
  /// a directory doc here for the day under test.
  SafDocumentFile? childResult = _doc('day');

  /// What `hasPersistedPermission` reports (reachability); a test may flip it.
  bool hasPermission = true;

  /// URIs passed to `list()`, in call order (lets a test assert the adapter
  /// listed the seeded tree/day uri).
  final List<String> listedUris = <String>[];

  /// `(uri, names)` pairs passed to `child()`, in call order.
  final List<List<String>> childCalls = <List<String>>[];

  @override
  Future<bool> hasPersistedPermission(
    String uri, {
    bool checkRead = true,
    bool checkWrite = false,
  }) async =>
      hasPermission;

  @override
  Future<List<SafDocumentFile>> list(String uri) async {
    listedUris.add(uri);
    return listResult;
  }

  @override
  Future<SafDocumentFile?> child(String uri, List<String> names) async {
    childCalls.add(<String>[uri, ...names]);
    return childResult;
  }
}

/// A VM-installable [SafStreamPlatform]. `readEntryForDay` reads each commit
/// marker's bytes through `SafStream.readFileBytes`; this fake returns seeded
/// bytes keyed by file uri. An unseeded uri throws (a missing file), which the
/// adapter maps to a skipped/corrupt candidate — exactly the isolation contract
/// under test. `listDays` never touches the stream plugin.
class _FakeSafStreamPlatform extends SafStreamPlatform
    with MockPlatformInterfaceMixin {
  /// Bytes returned by `readFileBytes`, keyed by file uri. A test seeds this
  /// per marker; reading an absent uri throws to model a missing file.
  final Map<String, Uint8List> bytesByUri = <String, Uint8List>{};

  @override
  Future<Uint8List> readFileBytes(String uri, {int? start, int? count}) async {
    final bytes = bytesByUri[uri];
    if (bytes == null) {
      throw Exception('no bytes seeded for $uri');
    }
    return bytes;
  }
}

/// Builds a [SafDocumentFile] with the fields `list()` returns; defaults to a
/// directory so day-folder cases stay terse.
SafDocumentFile _doc(String name, {bool isDir = true}) => SafDocumentFile(
      uri: 'content://tree/$name',
      name: name,
      isDir: isDir,
      length: isDir ? -1 : 0,
      lastModified: 0,
    );

/// A commit-marker [SafDocumentFile] (a file, not a dir) under the day dir,
/// named with the `_entry.json` suffix the adapter matches on. [name] is the
/// full marker filename so a test controls D028 descending-name selection.
SafDocumentFile _marker(String name) => SafDocumentFile(
      uri: 'content://tree/day/$name',
      name: name,
      isDir: false,
      length: 0,
      lastModified: 0,
    );

/// Encodes a raw entry.json [map] to the utf8 bytes the stream fake returns,
/// mirroring how a real entry.json is read back off disk.
Uint8List _jsonBytes(Map<String, dynamic> map) =>
    Uint8List.fromList(utf8.encode(jsonEncode(map)));

void main() {
  late _FakeSafUtilPlatform fakeUtil;
  late _FakeSafStreamPlatform fakeStream;

  setUp(() {
    fakeUtil = _FakeSafUtilPlatform();
    fakeStream = _FakeSafStreamPlatform();
    SafUtilPlatform.instance = fakeUtil;
    SafStreamPlatform.instance = fakeStream;
  });

  /// Builds a reader over the standard seeded tree, sharing the installed
  /// fakes.
  RealEntryReader buildReader() => RealEntryReader(
        FakePickedTreeStore(uri: 'content://tree/root'),
        safUtil: SafUtil(),
        safStream: SafStream(),
      );

  /// Seeds the day dir with one marker [name] holding [raw]'s JSON bytes,
  /// returning the marker doc so a test can read back its uri if needed.
  SafDocumentFile seedMarker(String name, Map<String, dynamic> raw) {
    final marker = _marker(name);
    fakeUtil.listResult = <SafDocumentFile>[...fakeUtil.listResult, marker];
    fakeStream.bytesByUri[marker.uri] = _jsonBytes(raw);
    return marker;
  }

  test(
      'listDays returns only YYYY-MM-DD day folders, sorted ascending, '
      'ignoring non-day dirs and files', () async {
    // Out-of-order day folders, plus a non-day directory and a file, to prove
    // the shape filter AND the sort. The fake delegates list() to this.
    fakeUtil.listResult = <SafDocumentFile>[
      _doc('2026-06-04'),
      _doc('2026-01-15'),
      _doc('Photos'), // non-day directory -> ignored
      _doc('2026-03-22'),
      // A file with a day-ish prefix — not a dir, not exact shape -> ignored.
      _doc('2026-06-04_notes', isDir: false),
      _doc('.thumbnails'), // non-day directory -> ignored
    ];
    final reader = RealEntryReader(
      FakePickedTreeStore(uri: 'content://tree/root'),
      safUtil: SafUtil(),
      safStream: SafStream(),
    );

    final days = await reader.listDays();

    expect(days, <String>['2026-01-15', '2026-03-22', '2026-06-04']);
    // The adapter listed the seeded tree uri, not something else.
    expect(fakeUtil.listedUris, <String>['content://tree/root']);
  });

  test(
      'readEntryForDay classifies a has-photo day (non-empty frames) as '
      'hasPhoto with a non-null entry', () async {
    // A real back+front capture, built through the same fixture the fake uses
    // so classification cannot drift between fake and real.
    final record = CaptureRecord(
      captureId: 'cap-1',
      startedAt: DateTime.utc(2026, 6, 4, 14, 30, 12),
      frames: <CapturedFrame>[
        CapturedFrame(
          lens: CameraLens.back,
          filePath: '/tmp/back.jpg',
          capturedAt: DateTime.utc(2026, 6, 4, 14, 30, 12),
        ),
        CapturedFrame(
          lens: CameraLens.front,
          filePath: '/tmp/front.jpg',
          capturedAt: DateTime.utc(2026, 6, 4, 14, 30, 13),
        ),
      ],
    );
    seedMarker(
      '2026-06-04_14-30-12_0000_entry.json',
      fakeHasPhotoDay(record),
    );
    final reader = buildReader();

    final entry = await reader.readEntryForDay('2026-06-04');

    expect(entry.state, DayState.hasPhoto);
    expect(entry.entry, isNotNull);
    expect(entry.entry!.frames, isNotEmpty);
    expect(entry.dayFolder, '2026-06-04');
    // The adapter resolved the day under the stored tree, then listed that day
    // dir (not the tree root) for markers.
    expect(fakeUtil.childCalls, <List<String>>[
      <String>['content://tree/root', '2026-06-04'],
    ]);
    expect(fakeUtil.listedUris, <String>['content://tree/day']);
  });

  test(
      'readEntryForDay classifies a no-photo day (empty frames, not missed) as '
      'noPhoto', () async {
    seedMarker(
      '2026-06-04_09-00-00_0000_entry.json',
      fakeNoPhotoDay(DateTime.utc(2026, 6, 4, 9)),
    );
    final reader = buildReader();

    final entry = await reader.readEntryForDay('2026-06-04');

    expect(entry.state, DayState.noPhoto);
    expect(entry.entry, isNotNull);
    expect(entry.entry!.frames, isEmpty);
    expect(entry.entry!.missed, isFalse);
  });

  test(
      'readEntryForDay classifies an unanswered day (empty frames + missed) as '
      'unanswered', () async {
    seedMarker(
      '2026-06-04_08-00-00_0000_entry.json',
      fakeUnansweredDay(DateTime.utc(2026, 6, 4, 8)),
    );
    final reader = buildReader();

    final entry = await reader.readEntryForDay('2026-06-04');

    expect(entry.state, DayState.unanswered);
    expect(entry.entry, isNotNull);
    expect(entry.entry!.missed, isTrue);
  });

  test(
      'readEntryForDay isolates a corrupt day (non-JSON bytes) to unknown '
      'without throwing', () async {
    // Bytes that are not JSON at all -> jsonDecode throws -> skipped candidate.
    final marker = _marker('2026-06-04_12-00-00_0000_entry.json');
    fakeUtil.listResult = <SafDocumentFile>[marker];
    fakeStream.bytesByUri[marker.uri] =
        Uint8List.fromList(utf8.encode('not json at all {'));
    final reader = buildReader();

    final entry = await reader.readEntryForDay('2026-06-04');

    expect(entry.state, DayState.unknown);
    expect(entry.entry, isNull);
  });

  test(
      'readEntryForDay isolates a corrupt day (valid JSON, bad lens token) to '
      'unknown without throwing', () async {
    // Valid JSON whose frame carries an unknown lens -> entryJsonParse throws
    // FormatException -> skipped candidate, day collapses to unknown.
    seedMarker(
      '2026-06-04_13-00-00_0000_entry.json',
      fakeCorruptByBadLensDay(DateTime.utc(2026, 6, 4, 13)),
    );
    final reader = buildReader();

    final entry = await reader.readEntryForDay('2026-06-04');

    expect(entry.state, DayState.unknown);
    expect(entry.entry, isNull);
  });

  test(
      'readEntryForDay throws StateError for an unlisted folder (child '
      'resolves to null)', () async {
    // child() returns null: the day was never listed / no longer exists. A
    // genuine programming error, kept visible — distinct from corrupt content.
    fakeUtil.childResult = null;
    final reader = buildReader();

    expect(
      () => reader.readEntryForDay('2099-01-01'),
      throwsStateError,
    );
  });

  test(
      'readEntryForDay classifies a folder with no _entry.json marker as '
      'unknown without throwing', () async {
    // A day dir holding only photos (no commit marker) — an interrupted
    // capture. Isolated to unknown, never thrown.
    fakeUtil.listResult = <SafDocumentFile>[
      _doc('2026-06-04_10-00-00_0000_back.jpg', isDir: false),
      _doc('2026-06-04_10-00-00_0000_front.jpg', isDir: false),
    ];
    final reader = buildReader();

    final entry = await reader.readEntryForDay('2026-06-04');

    expect(entry.state, DayState.unknown);
    expect(entry.entry, isNull);
  });

  test(
      'readEntryForDay (D028) prefers the real capture over a same-day missed '
      'marker regardless of write order', () async {
    // A multi-capture day: an EARLIER missed marker plus a LATER real capture.
    // Even though descending-name order visits the real capture first here, the
    // selection rule is frames-non-empty-wins, so seed them so the missed
    // marker sorts AFTER (later name) to prove frames — not name order alone —
    // decide. Missed at 16:00, real capture at 09:00: descending name visits
    // the 16:00 missed marker first, but the 09:00 real capture must win.
    seedMarker(
      '2026-06-04_16-00-00_0000_entry.json',
      fakeUnansweredDay(DateTime.utc(2026, 6, 4, 16)),
    );
    final record = CaptureRecord(
      captureId: 'cap-real',
      startedAt: DateTime.utc(2026, 6, 4, 9),
      frames: <CapturedFrame>[
        CapturedFrame(
          lens: CameraLens.back,
          filePath: '/tmp/back.jpg',
          capturedAt: DateTime.utc(2026, 6, 4, 9),
        ),
        CapturedFrame(
          lens: CameraLens.front,
          filePath: '/tmp/front.jpg',
          capturedAt: DateTime.utc(2026, 6, 4, 9, 0, 1),
        ),
      ],
    );
    seedMarker(
      '2026-06-04_09-00-00_0000_entry.json',
      fakeHasPhotoDay(record),
    );
    final reader = buildReader();

    final entry = await reader.readEntryForDay('2026-06-04');

    // The real (non-empty frames) capture wins over the later missed marker.
    expect(entry.state, DayState.hasPhoto);
    expect(entry.entry, isNotNull);
    expect(entry.entry!.captureId, 'cap-real');
    expect(entry.entry!.frames, isNotEmpty);
  });
}

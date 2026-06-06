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
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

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

  /// Per-last-name overrides for `child()`: when the final name in the `names`
  /// list matches a key here, that doc (or null) is returned instead of
  /// [childResult]. Lets a multi-pair test resolve a NAMED marker / frame file
  /// distinctly from the day dir. The default day-dir path (names == the day
  /// folder) still falls through to [childResult].
  final Map<String, SafDocumentFile?> childByName =
      <String, SafDocumentFile?>{};

  /// What `hasPersistedPermission` reports (reachability); a test may flip it.
  bool hasPermission = true;

  /// URIs passed to `list()`, in call order (lets a test assert the adapter
  /// listed the seeded tree/day uri).
  final List<String> listedUris = <String>[];

  /// `(uri, names)` pairs passed to `child()`, in call order.
  final List<List<String>> childCalls = <List<String>>[];

  /// `(uri, isDir)` pairs passed to `delete()`, in call order — lets a delete
  /// test assert exactly which files were removed (frames + marker).
  final List<({String uri, bool isDir})> deleteCalls =
      <({String uri, bool isDir})>[];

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
    if (names.isNotEmpty && childByName.containsKey(names.last)) {
      return childByName[names.last];
    }
    return childResult;
  }

  @override
  Future<void> delete(String uri, bool isDir) async {
    deleteCalls.add((uri: uri, isDir: isDir));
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

  /// Captured `writeFileBytes` calls, in order, so a note-write test can assert
  /// the adapter targeted the right
  /// `(treeUri, fileName, mime, bytes, overwrite)`.
  final List<_WriteCall> writeCalls = <_WriteCall>[];

  /// When true, `writeFileBytes` throws to model a mid-write I/O failure the
  /// adapter must translate into the typed StorageWriteFailed error.
  bool throwOnWrite = false;

  @override
  Future<Uint8List> readFileBytes(String uri, {int? start, int? count}) async {
    final bytes = bytesByUri[uri];
    if (bytes == null) {
      throw Exception('no bytes seeded for $uri');
    }
    return bytes;
  }

  @override
  Future<SafNewFile> writeFileBytes(
    String treeUri,
    String fileName,
    String mime,
    Uint8List data, {
    bool? overwrite,
  }) async {
    writeCalls.add(
      _WriteCall(treeUri, fileName, mime, data, overwrite: overwrite),
    );
    if (throwOnWrite) {
      throw Exception('forced write failure');
    }
    return SafNewFile(Uri.parse('$treeUri/$fileName'), fileName);
  }
}

/// One captured `writeFileBytes` invocation for note-write assertions.
class _WriteCall {
  const _WriteCall(
    this.treeUri,
    this.fileName,
    this.mime,
    this.data, {
    required this.overwrite,
  });

  final String treeUri;
  final String fileName;
  final String mime;
  final Uint8List data;
  final bool? overwrite;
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

  test(
      'writeNoteForDay fills the note slot additively and re-persists over the '
      'existing _entry.json child (overwrite:true, application/json)', () async {
    // A has-photo day whose entry.json the adapter must read, note-fill, and
    // write back over the SAME child name.
    final record = CaptureRecord(
      captureId: 'cap-note',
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
    const markerName = '2026-06-04_14-30-12_0000_entry.json';
    seedMarker(markerName, fakeHasPhotoDay(record));
    final reader = buildReader();

    await reader.writeNoteForDay('2026-06-04', 'a quiet morning');

    // Exactly one write, targeting the day dir uri with the EXISTING child name
    // so overwrite hits the real file (not a generated duplicate).
    expect(fakeStream.writeCalls, hasLength(1));
    final call = fakeStream.writeCalls.single;
    expect(call.treeUri, 'content://tree/day');
    expect(call.fileName, markerName);
    expect(call.mime, 'application/json');
    expect(call.overwrite, isTrue);

    // The written bytes decode + parse to the SAME record with ONLY the note
    // filled: note observable, schemaVersion/captureId/frames unchanged.
    final written = entryJsonParse(
      jsonDecode(utf8.decode(call.data)) as Map<String, dynamic>,
    );
    expect(entryJsonNote(written), 'a quiet morning');
    expect(written.schemaVersion, entryJsonSchemaVersion);
    expect(written.captureId, 'cap-note');
    expect(written.frames, hasLength(2));
    expect(written.frames[0].lens, CameraLens.back);
    expect(written.frames[1].lens, CameraLens.front);
  });

  test(
      'writeNoteForDay (D028) writes onto the real capture, not a later missed '
      'marker, reusing that real capture child name', () async {
    // Same multi-capture shape as the read D028 test: a LATER missed marker and
    // an EARLIER real capture. The note must land on the real capture's file.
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
    const realMarkerName = '2026-06-04_09-00-00_0000_entry.json';
    seedMarker(realMarkerName, fakeHasPhotoDay(record));
    final reader = buildReader();

    await reader.writeNoteForDay('2026-06-04', 'real capture note');

    final call = fakeStream.writeCalls.single;
    // Wrote over the real capture's child, not the later missed marker.
    expect(call.fileName, realMarkerName);
    final written = entryJsonParse(
      jsonDecode(utf8.decode(call.data)) as Map<String, dynamic>,
    );
    expect(written.captureId, 'cap-real');
    expect(entryJsonNote(written), 'real capture note');
  });

  test('writeNoteForDay checks WRITE reachability (checkWrite:true)', () async {
    // The note write performs a write, so the adapter must reachability-check
    // with checkWrite — surfacing a missing WRITE grant as the unreachable
    // typed error, distinct from a read-grant check.
    seedMarker(
      '2026-06-04_10-00-00_0000_entry.json',
      fakeHasPhotoDay(
        CaptureRecord(
          captureId: 'cap-x',
          startedAt: DateTime.utc(2026, 6, 4, 10),
          frames: <CapturedFrame>[
            CapturedFrame(
              lens: CameraLens.back,
              filePath: '/tmp/back.jpg',
              capturedAt: DateTime.utc(2026, 6, 4, 10),
            ),
            CapturedFrame(
              lens: CameraLens.front,
              filePath: '/tmp/front.jpg',
              capturedAt: DateTime.utc(2026, 6, 4, 10, 0, 1),
            ),
          ],
        ),
      ),
    );
    fakeUtil.hasPermission = false;
    final reader = buildReader();

    await expectLater(
      () => reader.writeNoteForDay('2026-06-04', 'n'),
      throwsA(isA<StorageFolderUnreachable>()),
    );
    // No write attempted once unreachable.
    expect(fakeStream.writeCalls, isEmpty);
  });

  test('writeNoteForDay surfaces a write failure as StorageWriteFailed',
      () async {
    seedMarker(
      '2026-06-04_11-00-00_0000_entry.json',
      fakeHasPhotoDay(
        CaptureRecord(
          captureId: 'cap-y',
          startedAt: DateTime.utc(2026, 6, 4, 11),
          frames: <CapturedFrame>[
            CapturedFrame(
              lens: CameraLens.back,
              filePath: '/tmp/back.jpg',
              capturedAt: DateTime.utc(2026, 6, 4, 11),
            ),
            CapturedFrame(
              lens: CameraLens.front,
              filePath: '/tmp/front.jpg',
              capturedAt: DateTime.utc(2026, 6, 4, 11, 0, 1),
            ),
          ],
        ),
      ),
    );
    fakeStream.throwOnWrite = true;
    final reader = buildReader();

    await expectLater(
      () => reader.writeNoteForDay('2026-06-04', 'n'),
      throwsA(isA<StorageWriteFailed>()),
    );
  });

  test('writeNoteForDay throws StateError for an unlisted folder', () async {
    // child() returns null: the day was never listed. A programming error,
    // kept visible — matching readEntryForDay and FakeEntryReader.
    fakeUtil.childResult = null;
    final reader = buildReader();

    await expectLater(
      () => reader.writeNoteForDay('2099-01-01', 'n'),
      throwsStateError,
    );
  });

  test(
      'FakeEntryReader.writeNoteForDay makes the note observable via a '
      'follow-up readEntryForDay', () async {
    // The fake mirrors the real adapter's additive note write-back so S04 can
    // assert note round-tripping entirely under the VM.
    final reader = FakeEntryReader(<String, Map<String, dynamic>>{
      '2026-06-04': fakeHasPhotoDay(
        CaptureRecord(
          captureId: 'cap-fake',
          startedAt: DateTime.utc(2026, 6, 4, 12),
          frames: <CapturedFrame>[
            CapturedFrame(
              lens: CameraLens.back,
              filePath: '/tmp/back.jpg',
              capturedAt: DateTime.utc(2026, 6, 4, 12),
            ),
            CapturedFrame(
              lens: CameraLens.front,
              filePath: '/tmp/front.jpg',
              capturedAt: DateTime.utc(2026, 6, 4, 12, 0, 1),
            ),
          ],
        ),
      ),
    });

    // Note starts unset.
    expect(entryJsonNote((await reader.readEntryForDay('2026-06-04')).entry!),
        isNull);

    await reader.writeNoteForDay('2026-06-04', 'observed via read-back');

    final after = await reader.readEntryForDay('2026-06-04');
    expect(after.state, DayState.hasPhoto);
    expect(entryJsonNote(after.entry!), 'observed via read-back');
    // The rest of the record is untouched by the additive fill.
    expect(after.entry!.captureId, 'cap-fake');
    expect(after.entry!.frames, hasLength(2));
  });

  test('FakeEntryReader.writeNoteForDay throws StateError for an unlisted '
      'folder', () async {
    final reader = FakeEntryReader(<String, Map<String, dynamic>>{
      '2026-06-04': fakeNoPhotoDay(DateTime.utc(2026, 6, 4)),
    });

    await expectLater(
      () => reader.writeNoteForDay('2099-01-01', 'n'),
      throwsStateError,
    );
  });

  // --- M005 UAT round 3: multi-pair detail + per-pair note + delete seam ---

  /// A two-frame has-photo record at [startedAt] (back then front).
  CaptureRecord pairRecord(String id, DateTime startedAt) => CaptureRecord(
        captureId: id,
        startedAt: startedAt,
        frames: <CapturedFrame>[
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/$id-back.jpg',
            capturedAt: startedAt,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/$id-front.jpg',
            capturedAt: startedAt,
          ),
        ],
      );

  test(
      'readEntriesForDay returns ALL parseable markers newest-first, each with '
      'its own entryFile, skipping a corrupt marker', () async {
    // Three markers in the day dir: two real captures (09:00, 16:00) and one
    // corrupt. readEntriesForDay returns both real pairs newest-first and drops
    // the corrupt marker entirely (not surfaced as an unknown entry).
    final early = pairRecord('cap-09', DateTime.utc(2026, 6, 4, 9));
    final late = pairRecord('cap-16', DateTime.utc(2026, 6, 4, 16));
    const earlyName = '2026-06-04_09-00-00_0000_entry.json';
    const lateName = '2026-06-04_16-00-00_0000_entry.json';
    const corruptName = '2026-06-04_12-00-00_0000_entry.json';
    seedMarker(earlyName, fakeHasPhotoDay(early));
    seedMarker(lateName, fakeHasPhotoDay(late));
    // A corrupt marker: valid filename, non-JSON bytes.
    final corruptMarker = _marker(corruptName);
    fakeUtil.listResult = <SafDocumentFile>[
      ...fakeUtil.listResult,
      corruptMarker,
    ];
    fakeStream.bytesByUri[corruptMarker.uri] =
        Uint8List.fromList(utf8.encode('not json {'));
    final reader = buildReader();

    final entries = await reader.readEntriesForDay('2026-06-04');

    expect(entries, hasLength(2));
    // Newest-first: 16:00 then 09:00.
    expect(entries[0].entry!.captureId, 'cap-16');
    expect(entries[0].entryFile, lateName);
    expect(entries[1].entry!.captureId, 'cap-09');
    expect(entries[1].entryFile, earlyName);
  });

  test(
      'readEntriesForDay returns empty list for a day with no parseable marker',
      () async {
    // Only photos, no commit marker.
    fakeUtil.listResult = <SafDocumentFile>[
      _doc('2026-06-04_10-00-00_0000_back.jpg', isDir: false),
    ];
    final reader = buildReader();

    expect(await reader.readEntriesForDay('2026-06-04'), isEmpty);
  });

  test('readEntriesForDay throws StateError for an unlisted folder', () async {
    fakeUtil.childResult = null;
    final reader = buildReader();

    await expectLater(
      () => reader.readEntriesForDay('2099-01-01'),
      throwsStateError,
    );
  });

  test(
      'writeNoteForCapture writes onto the NAMED marker (not the D028 pick), '
      'reusing that child name, overwrite:true', () async {
    // Two real captures; write a note onto the EARLIER (09:00) one explicitly,
    // proving per-pair addressing rather than always the most-recent.
    final early = pairRecord('cap-09', DateTime.utc(2026, 6, 4, 9));
    const earlyName = '2026-06-04_09-00-00_0000_entry.json';
    final earlyMarker = _marker(earlyName);
    fakeUtil.listResult = <SafDocumentFile>[earlyMarker];
    fakeStream.bytesByUri[earlyMarker.uri] = _jsonBytes(fakeHasPhotoDay(early));
    // The named-marker child() resolves to the marker doc so the adapter reads
    // its current bytes before the additive note fill.
    fakeUtil.childByName[earlyName] = earlyMarker;
    final reader = buildReader();

    await reader.writeNoteForCapture('2026-06-04', earlyName, 'note on early');

    final call = fakeStream.writeCalls.single;
    expect(call.fileName, earlyName);
    expect(call.mime, 'application/json');
    expect(call.overwrite, isTrue);
    final written = entryJsonParse(
      jsonDecode(utf8.decode(call.data)) as Map<String, dynamic>,
    );
    expect(written.captureId, 'cap-09');
    expect(entryJsonNote(written), 'note on early');
  });

  test('writeNoteForCapture throws StateError for an unknown marker', () async {
    fakeUtil.childByName['2026-06-04_missing_entry.json'] = null;
    final reader = buildReader();

    await expectLater(
      () => reader.writeNoteForCapture(
        '2026-06-04',
        '2026-06-04_missing_entry.json',
        'n',
      ),
      throwsStateError,
    );
  });

  test('writeNoteForCapture checks WRITE reachability (checkWrite:true)',
      () async {
    fakeUtil.hasPermission = false;
    final reader = buildReader();

    await expectLater(
      () =>
          reader.writeNoteForCapture('2026-06-04', 'x_entry.json', 'n'),
      throwsA(isA<StorageFolderUnreachable>()),
    );
    expect(fakeStream.writeCalls, isEmpty);
  });

  test(
      'deleteEntry removes the marker AND both frame photos by name '
      '(no orphans)', () async {
    final record = pairRecord('cap-del', DateTime.utc(2026, 6, 4, 14, 30, 12));
    const markerName = '2026-06-04_14-30-12_0000_entry.json';
    final backName = entryFileName(record.startedAt, CameraLens.back);
    final frontName = entryFileName(record.startedAt, CameraLens.front);
    final markerDoc = _marker(markerName);
    fakeStream.bytesByUri[markerDoc.uri] = _jsonBytes(fakeHasPhotoDay(record));
    // Named child() resolution: the marker + both frames resolve to file docs.
    fakeUtil.childByName[markerName] = markerDoc;
    fakeUtil.childByName[backName] = _doc(backName, isDir: false);
    fakeUtil.childByName[frontName] = _doc(frontName, isDir: false);
    final reader = buildReader();

    await reader.deleteEntry('2026-06-04', markerName);

    // Three deletes: both frames and the marker, all as files (isDir false).
    final deletedUris = fakeUtil.deleteCalls.map((c) => c.uri).toSet();
    expect(
      deletedUris,
      containsAll(<String>[
        markerDoc.uri,
        _doc(backName, isDir: false).uri,
        _doc(frontName, isDir: false).uri,
      ]),
    );
    expect(fakeUtil.deleteCalls.every((c) => !c.isDir), isTrue);
  });

  test('deleteEntry tolerates an already-absent marker (idempotent)', () async {
    fakeUtil.childByName['2026-06-04_gone_entry.json'] = null;
    final reader = buildReader();

    // No throw, no delete attempted.
    await reader.deleteEntry('2026-06-04', '2026-06-04_gone_entry.json');
    expect(fakeUtil.deleteCalls, isEmpty);
  });

  test('deleteEntry checks WRITE reachability (checkWrite:true)', () async {
    fakeUtil.hasPermission = false;
    final reader = buildReader();

    await expectLater(
      () => reader.deleteEntry('2026-06-04', 'x_entry.json'),
      throwsA(isA<StorageFolderUnreachable>()),
    );
    expect(fakeUtil.deleteCalls, isEmpty);
  });

  test(
      'FakeEntryReader.readEntriesForDay mirrors the real adapter: all pairs '
      'newest-first via the pairs seed', () async {
    final early = pairRecord('cap-09', DateTime.utc(2026, 6, 4, 9));
    final late = pairRecord('cap-16', DateTime.utc(2026, 6, 4, 16));
    const earlyName = '2026-06-04_09-00-00_0000_entry.json';
    const lateName = '2026-06-04_16-00-00_0000_entry.json';
    final reader = FakeEntryReader(
      const <String, Map<String, dynamic>>{},
      pairs: <String, List<FakePair>>{
        '2026-06-04': <FakePair>[
          FakePair(earlyName, fakeHasPhotoDay(early)),
          FakePair(lateName, fakeHasPhotoDay(late)),
        ],
      },
    );

    final entries = await reader.readEntriesForDay('2026-06-04');
    expect(
      entries.map((e) => e.entry!.captureId),
      <String>['cap-16', 'cap-09'],
    );
    expect(entries.map((e) => e.entryFile), <String>[lateName, earlyName]);
  });

  test(
      'FakeEntryReader.writeNoteForCapture mutates only the named pair, '
      'observable via readEntriesForDay', () async {
    final early = pairRecord('cap-09', DateTime.utc(2026, 6, 4, 9));
    final late = pairRecord('cap-16', DateTime.utc(2026, 6, 4, 16));
    const earlyName = '2026-06-04_09-00-00_0000_entry.json';
    const lateName = '2026-06-04_16-00-00_0000_entry.json';
    final reader = FakeEntryReader(
      const <String, Map<String, dynamic>>{},
      pairs: <String, List<FakePair>>{
        '2026-06-04': <FakePair>[
          FakePair(earlyName, fakeHasPhotoDay(early)),
          FakePair(lateName, fakeHasPhotoDay(late)),
        ],
      },
    );

    await reader.writeNoteForCapture('2026-06-04', earlyName, 'only early');

    final after = await reader.readEntriesForDay('2026-06-04');
    final earlyEntry = after.firstWhere((e) => e.entryFile == earlyName);
    final lateEntry = after.firstWhere((e) => e.entryFile == lateName);
    expect(entryJsonNote(earlyEntry.entry!), 'only early');
    // The other pair is untouched.
    expect(entryJsonNote(lateEntry.entry!), isNull);
  });

  test(
      'FakeEntryReader.deleteEntry drops only the named pair from '
      'readEntriesForDay', () async {
    final early = pairRecord('cap-09', DateTime.utc(2026, 6, 4, 9));
    final late = pairRecord('cap-16', DateTime.utc(2026, 6, 4, 16));
    const earlyName = '2026-06-04_09-00-00_0000_entry.json';
    const lateName = '2026-06-04_16-00-00_0000_entry.json';
    final reader = FakeEntryReader(
      const <String, Map<String, dynamic>>{},
      pairs: <String, List<FakePair>>{
        '2026-06-04': <FakePair>[
          FakePair(earlyName, fakeHasPhotoDay(early)),
          FakePair(lateName, fakeHasPhotoDay(late)),
        ],
      },
    );

    await reader.deleteEntry('2026-06-04', earlyName);

    final after = await reader.readEntriesForDay('2026-06-04');
    expect(after, hasLength(1));
    expect(after.single.entryFile, lateName);
  });
}

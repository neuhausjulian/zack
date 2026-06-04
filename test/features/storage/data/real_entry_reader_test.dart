// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
// Transitive via saf_util/saf_stream; used only in this VM test to disable the
// platform-interface token guard.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_stream/saf_stream_platform_interface.dart';
import 'package:saf_util/saf_util.dart';
import 'package:saf_util/saf_util_platform_interface.dart';
import 'package:zack/features/storage/data/real_entry_reader.dart';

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
  List<SafDocumentFile> listResult = const <SafDocumentFile>[];

  /// What `hasPersistedPermission` reports (reachability); a test may flip it.
  bool hasPermission = true;

  /// URIs passed to `list()`, in call order (lets a test assert the adapter
  /// listed the seeded tree uri).
  final List<String> listedUris = <String>[];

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
}

/// A VM-installable [SafStreamPlatform] with no overrides — present only so the
/// real `SafStream()` handle can be constructed without hitting a method
/// channel. `listDays` never touches the stream plugin (read/write of bytes
/// lands in T02/T03); any accidental call inherits UnimplementedError.
class _FakeSafStreamPlatform extends SafStreamPlatform
    with MockPlatformInterfaceMixin {}

/// Builds a [SafDocumentFile] with the fields `list()` returns; defaults to a
/// directory so day-folder cases stay terse.
SafDocumentFile _doc(String name, {bool isDir = true}) => SafDocumentFile(
      uri: 'content://tree/$name',
      name: name,
      isDir: isDir,
      length: isDir ? -1 : 0,
      lastModified: 0,
    );

void main() {
  late _FakeSafUtilPlatform fakeUtil;

  setUp(() {
    fakeUtil = _FakeSafUtilPlatform();
    SafUtilPlatform.instance = fakeUtil;
    SafStreamPlatform.instance = _FakeSafStreamPlatform();
  });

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
}

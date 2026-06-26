// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/data/location_source_provider.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';
import 'package:zack/features/scheduling/data/schedule_state_store_provider.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/data/entry_repository_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';

import '../../scheduling/data/fake_schedule_state_store.dart';
import '../../storage/data/fake_entry_repository.dart';
import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../data/fake_location_source.dart';
import 'capture_persist_test.dart';

/// Reads the single committed entry.json under the fake repo's [tree] and
/// returns its parsed map.
///
/// The success arm writes exactly one YYYY-MM-DD day folder holding one
/// `*_entry.json` commit marker; this locates and decodes it so the test can
/// assert the punctuality slot the controller routed into persist.
Map<String, dynamic> readEntryJson(Directory tree) {
  final dayDirs = tree.listSync().whereType<Directory>().toList();
  expect(dayDirs, hasLength(1), reason: 'one YYYY-MM-DD folder');
  final entries = dayDirs.single
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('_entry.json'))
      .toList();
  expect(entries, hasLength(1), reason: 'one entry.json commit marker');
  return jsonDecode(entries.single.readAsStringSync()) as Map<String, dynamic>;
}

/// Drives the autoDispose [captureControllerProvider] over VM fakes — geo ON
/// (so the strip is skipped and the JPEG bytes pass through), a real
/// [FakeEntryRepository] behind the recording [StubEntryRepository], and the
/// supplied [scheduleStore] — and returns the wired container so a test can run
/// `persistRecord` to completion.
ProviderContainer buildContainer({
  required FakeEntryRepository delegate,
  required FakeScheduleStateStore scheduleStore,
}) {
  final container = ProviderContainer(
    overrides: [
      entryRepositoryProvider
          .overrideWithValue(StubEntryRepository(delegate: delegate)),
      // Geo ON so persist skips stripGpsExif and writes the source JPEG bytes
      // straight through — keeps this test focused on the punctuality wiring.
      geoTagPreferenceStoreProvider
          .overrideWithValue(FakeGeoTagPreferenceStore(enabled: true)),
      // Geo ON: inject the plugin-free fake (null fix -> un-tagged
      // soft-fallback) so the real LocationSource MethodChannel never touches
      // the VM. This test asserts punctuality wiring, not geo, so a null fix
      // is fine.
      locationSourceProvider.overrideWithValue(FakeLocationSource()),
      scheduleStateStoreProvider.overrideWithValue(scheduleStore),
    ],
  );
  addTearDown(container.dispose);
  // captureControllerProvider is autoDispose; keep a listener alive across the
  // persist awaits so the notifier is not disposed mid-flight (setting state on
  // a disposed Ref throws).
  container.listen(captureControllerProvider, (_, _) {});
  return container;
}

void main() {
  group('CaptureController scheduled-capture punctuality (D023/R001)', () {
    test(
        '(a) a plan seeded for the capture date: persist gets a filled, '
        'correct punctuality and the plan is cleared (clearCount == 1)',
        () async {
      final delegate = FakeEntryRepository();
      addTearDown(() => delegate.tree.deleteSync(recursive: true));

      // Build a real JPEG record; capture began at a known local instant.
      final src =
          Directory.systemTemp.createTempSync('scheduled_punctuality_src_a_');
      addTearDown(() => src.deleteSync(recursive: true));
      final record = buildRealRecord(src);
      final startedAt = record.startedAt;

      // Plan fired 30 minutes before the capture (well past the 5-min grace),
      // drawn for the capture's own local calendar date → this capture answers
      // it and lands late by 30 minutes.
      final plannedAt = startedAt.subtract(const Duration(minutes: 30));
      final scheduleStore = FakeScheduleStateStore(
        planned: PlannedPrompt(
          plannedAt: plannedAt,
          forDate: DateTime(startedAt.year, startedAt.month, startedAt.day),
        ),
      );

      final container = buildContainer(
        delegate: delegate,
        scheduleStore: scheduleStore,
      );

      await container
          .read(captureControllerProvider.notifier)
          .persistRecord(record);

      expect(
        container.read(captureControllerProvider),
        isA<CaptureReviewing>(),
      );

      // The committed entry.json carries a filled punctuality at
      // schemaVersion 1 whose verdict matches the seeded 30-min-late instant.
      final json = readEntryJson(delegate.tree);
      expect(json['schemaVersion'], entryJsonSchemaVersion);
      final data = entryJsonParse(json);
      final punctuality = entryJsonPunctuality(data);
      expect(punctuality, isNotNull,
          reason: 'scheduled capture fills the slot');
      final expected = computePunctuality(plannedAt, startedAt);
      expect(punctuality!.status, PunctualityStatus.late);
      expect(punctuality.status, expected.status);
      expect(punctuality.lateBy, expected.lateBy);

      // Clearing the plan is the durable 'answered' signal MissedEntrySweep
      // reads — it happened exactly once on the committed capture.
      expect(scheduleStore.clearCount, 1);
      expect(scheduleStore.planned, isNull);
    });

    test(
        '(b) no plan seeded: persist gets punctuality null (spontaneous) and '
        'the plan is retained (clearCount == 0)', () async {
      final delegate = FakeEntryRepository();
      addTearDown(() => delegate.tree.deleteSync(recursive: true));

      final src =
          Directory.systemTemp.createTempSync('scheduled_punctuality_src_b_');
      addTearDown(() => src.deleteSync(recursive: true));
      final record = buildRealRecord(src);

      // Nothing planned → spontaneous capture.
      final scheduleStore = FakeScheduleStateStore();

      final container = buildContainer(
        delegate: delegate,
        scheduleStore: scheduleStore,
      );

      await container
          .read(captureControllerProvider.notifier)
          .persistRecord(record);

      expect(
        container.read(captureControllerProvider),
        isA<CaptureReviewing>(),
      );

      // The committed entry.json keeps the reserved punctuality slot null.
      final json = readEntryJson(delegate.tree);
      expect(json['schemaVersion'], entryJsonSchemaVersion);
      final data = entryJsonParse(json);
      expect(entryJsonPunctuality(data), isNull,
          reason: 'spontaneous capture leaves the slot null');

      // No plan existed, so nothing was cleared.
      expect(scheduleStore.clearCount, 0);
    });
  });
}

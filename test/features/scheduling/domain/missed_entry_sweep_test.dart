// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';
import 'package:zack/features/scheduling/domain/missed_entry_sweep.dart';
import 'package:zack/features/storage/domain/entry_json.dart';

import '../../storage/data/fake_entry_repository.dart';
import '../data/fake_schedule_state_store.dart';

void main() {
  // A fixed "today" so the today/past comparison is deterministic and not
  // dependent on the wall clock.
  final today = DateTime(2026, 6, 4, 11);
  final yesterday = DateTime(2026, 6, 3, 8, 30);

  late FakeEntryRepository repo;

  setUp(() {
    repo = FakeEntryRepository();
  });

  tearDown(() {
    if (repo.tree.existsSync()) {
      repo.tree.deleteSync(recursive: true);
    }
  });

  /// All entry.json commit markers anywhere under the fake tree.
  List<File> entryJsonFiles() => repo.tree
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('_entry.json'))
      .toList();

  test('past unanswered plan rolls over to exactly one neutral missed entry',
      () async {
    final store = FakeScheduleStateStore(
      planned: PlannedPrompt(plannedAt: yesterday, forDate: yesterday),
    );
    final sweep = MissedEntrySweep(
      scheduleStateStore: store,
      entryRepository: repo,
    );

    final rolled = await sweep.sweep(today);

    expect(rolled, isTrue, reason: 'a past unanswered plan must roll over');

    final entries = entryJsonFiles();
    expect(entries, hasLength(1),
        reason: 'exactly one missed entry.json is written');

    final decoded = jsonDecode(await entries.single.readAsString())
        as Map<String, dynamic>;
    final parsed = entryJsonParse(decoded);
    expect(parsed.missed, isTrue, reason: 'neutral missed marker on disk');
    expect(parsed.frames, isEmpty, reason: 'a miss has no photos');

    expect(store.clearCount, 1, reason: 'the plan is cleared after rollover');
    expect(store.planned, isNull, reason: 'no plan remains after rollover');
  });

  test('no plan stored is a no-op', () async {
    final store = FakeScheduleStateStore();
    final sweep = MissedEntrySweep(
      scheduleStateStore: store,
      entryRepository: repo,
    );

    final rolled = await sweep.sweep(today);

    expect(rolled, isFalse, reason: 'nothing planned => nothing to do');
    expect(entryJsonFiles(), isEmpty, reason: 'no file written');
    expect(store.clearCount, 0, reason: 'clearPlanned is never called');
  });

  test("today's plan is still live and is retained", () async {
    final store = FakeScheduleStateStore(
      planned: PlannedPrompt(plannedAt: today, forDate: today),
    );
    final sweep = MissedEntrySweep(
      scheduleStateStore: store,
      entryRepository: repo,
    );

    final rolled = await sweep.sweep(today);

    expect(rolled, isFalse, reason: 'today is live; do not roll it over');
    expect(entryJsonFiles(), isEmpty, reason: 'nothing written for a live day');
    expect(store.clearCount, 0, reason: 'the live plan is retained');
    expect(store.planned, isNotNull, reason: 'the live plan is retained');
  });
}

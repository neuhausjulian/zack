// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';
import 'package:zack/features/scheduling/domain/scheduling_window.dart';

import 'fake_schedule_config_store.dart';
import 'fake_schedule_state_store.dart';

void main() {
  group('FakeScheduleConfigStore', () {
    test('defaults to SchedulingWindow.defaults when nothing seeded', () async {
      final store = FakeScheduleConfigStore();
      final config = await store.readConfig();
      const defaults = SchedulingWindow.defaults();
      expect(config.startMinuteOfDay, defaults.startMinuteOfDay);
      expect(config.endMinuteOfDay, defaults.endMinuteOfDay);
      expect(config.generatorEnabled, isTrue);
      expect(store.writes, isEmpty);
    });

    test('write then read round-trips a custom window', () async {
      final store = FakeScheduleConfigStore();
      const custom = SchedulingWindow(
        startMinuteOfDay: 8 * 60,
        endMinuteOfDay: 20 * 60,
        generatorEnabled: false,
      );

      await store.writeConfig(custom);
      final read = await store.readConfig();

      expect(read.startMinuteOfDay, 8 * 60);
      expect(read.endMinuteOfDay, 20 * 60);
      expect(read.generatorEnabled, isFalse);
      expect(store.writes, hasLength(1));
      expect(store.writes.single, same(custom));
    });

    test('seeded config is returned without a write', () async {
      const seeded = SchedulingWindow(
        startMinuteOfDay: 600,
        endMinuteOfDay: 1200,
      );
      final store = FakeScheduleConfigStore(config: seeded);
      expect((await store.readConfig()).startMinuteOfDay, 600);
      expect(store.writes, isEmpty);
    });
  });

  group('FakeScheduleStateStore', () {
    final planned = PlannedPrompt(
      plannedAt: DateTime(2026, 6, 4, 14, 37),
      forDate: DateTime(2026, 6, 4),
    );

    test('defaults to null planned prompt when nothing seeded', () async {
      final store = FakeScheduleStateStore();
      expect(await store.readPlanned(), isNull);
      expect(store.writes, isEmpty);
      expect(store.clearCount, 0);
    });

    test('write then read round-trips the planned prompt', () async {
      final store = FakeScheduleStateStore();

      await store.writePlanned(planned);
      final read = await store.readPlanned();

      expect(read, isNotNull);
      expect(read!.plannedAt, DateTime(2026, 6, 4, 14, 37));
      expect(read.forDate, DateTime(2026, 6, 4));
      expect(read, equals(planned));
      expect(store.writes, hasLength(1));
    });

    test('clearPlanned removes any stored plan', () async {
      final store = FakeScheduleStateStore(planned: planned);
      expect(await store.readPlanned(), isNotNull);

      await store.clearPlanned();

      expect(await store.readPlanned(), isNull);
      expect(store.clearCount, 1);
    });
  });

  group('PlannedPrompt value semantics', () {
    test('equal when plannedAt and forDate match', () {
      final a = PlannedPrompt(
        plannedAt: DateTime(2026, 6, 4, 14, 37),
        forDate: DateTime(2026, 6, 4),
      );
      final b = PlannedPrompt(
        plannedAt: DateTime(2026, 6, 4, 14, 37),
        forDate: DateTime(2026, 6, 4),
      );
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('unequal when forDate differs even if plannedAt matches', () {
      final a = PlannedPrompt(
        plannedAt: DateTime(2026, 6, 4, 14, 37),
        forDate: DateTime(2026, 6, 4),
      );
      final b = PlannedPrompt(
        plannedAt: DateTime(2026, 6, 4, 14, 37),
        forDate: DateTime(2026, 6, 5),
      );
      expect(a, isNot(equals(b)));
    });
  });
}

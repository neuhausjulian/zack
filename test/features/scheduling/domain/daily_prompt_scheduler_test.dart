// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';
import 'package:zack/features/scheduling/domain/daily_prompt_scheduler.dart';
import 'package:zack/features/scheduling/domain/scheduling_window.dart';

import '../../notifications/data/fake_notification_scheduler.dart';
import '../data/fake_schedule_config_store.dart';
import '../data/fake_schedule_state_store.dart';

void main() {
  late FakeScheduleConfigStore configStore;
  late FakeScheduleStateStore stateStore;
  late FakeNotificationScheduler scheduler;

  DailyPromptScheduler buildOrchestrator() => DailyPromptScheduler(
        configStore: configStore,
        stateStore: stateStore,
        notificationScheduler: scheduler,
      );

  int minuteOfDay(DateTime instant) => instant.hour * 60 + instant.minute;

  setUp(() {
    stateStore = FakeScheduleStateStore();
    scheduler = FakeNotificationScheduler();
  });

  tearDown(() async {
    await scheduler.dispose();
  });

  test(
    'generator disabled plans nothing and cancels the pending notification',
    () async {
      configStore = FakeScheduleConfigStore(
        config: const SchedulingWindow(generatorEnabled: false),
      );
      final orchestrator = buildOrchestrator();
      final today = DateTime(2026, 6, 4);

      final result = await orchestrator.ensurePlannedFor(
        today,
        rng: Random(7),
      );

      expect(result, isNull, reason: 'spontaneous-only plans nothing');
      expect(stateStore.writes, isEmpty);
      expect(scheduler.scheduled, isEmpty);
      expect(
        scheduler.cancelled,
        contains(DailyPromptScheduler.defaultNotificationId),
        reason: 'the pending planned notification is cancelled',
      );
      expect(stateStore.clearCount, 1, reason: 'the stored plan is cleared');
    },
  );

  test(
    'default window plans one prompt inside [540,1320) on today and schedules '
    'it at exactly that instant',
    () async {
      configStore = FakeScheduleConfigStore(
        config: const SchedulingWindow.defaults(),
      );
      final orchestrator = buildOrchestrator();
      final today = DateTime(2026, 6, 4);

      final result = await orchestrator.ensurePlannedFor(
        today,
        rng: Random(42),
      );

      expect(result, isNotNull);
      final planned = result!;

      // On today's calendar day.
      expect(planned.forDate, today);
      expect(planned.plannedAt.year, today.year);
      expect(planned.plannedAt.month, today.month);
      expect(planned.plannedAt.day, today.day);

      // Minute-of-day inside the default window [540, 1320).
      final mod = minuteOfDay(planned.plannedAt);
      expect(mod, greaterThanOrEqualTo(540));
      expect(mod, lessThan(1320));

      // Exactly one PlannedPrompt written.
      expect(stateStore.writes, hasLength(1));
      expect(stateStore.writes.single, planned);

      // Exactly one notification scheduled, at the planned instant.
      expect(scheduler.scheduled, hasLength(1));
      final scheduled = scheduler.scheduled.single;
      expect(scheduled.id, DailyPromptScheduler.defaultNotificationId);
      expect(scheduled.at, planned.plannedAt);

      // Nothing cancelled when the generator is on.
      expect(scheduler.cancelled, isEmpty);
    },
  );

  test(
    'custom fixed-end window is honored end-to-end across many seeds',
    () async {
      const start = 600; // 10:00
      const end = 660; // 11:00
      final today = DateTime(2026, 6, 4);

      for (var seed = 0; seed < 50; seed++) {
        // Fresh seam state per draw so each is independent.
        stateStore = FakeScheduleStateStore();
        scheduler = FakeNotificationScheduler();
        configStore = FakeScheduleConfigStore(
          config: const SchedulingWindow(
            startMinuteOfDay: start,
            endMinuteOfDay: end,
          ),
        );
        final orchestrator = buildOrchestrator();

        final result = await orchestrator.ensurePlannedFor(
          today,
          rng: Random(seed),
        );

        expect(result, isNotNull);
        final mod = minuteOfDay(result!.plannedAt);
        expect(
          mod,
          greaterThanOrEqualTo(start),
          reason: 'seed $seed drew below the window start',
        );
        expect(
          mod,
          lessThan(end),
          reason: 'seed $seed drew at/after the fixed-end',
        );

        await scheduler.dispose();
      }
    },
  );

  test(
    'idempotent: today already planned returns the existing plan and writes / '
    'schedules nothing new',
    () async {
      final today = DateTime(2026, 6, 4);
      final existing = PlannedPrompt(
        plannedAt: DateTime(2026, 6, 4, 14, 30),
        forDate: today,
      );
      stateStore = FakeScheduleStateStore(planned: existing);
      configStore = FakeScheduleConfigStore(
        config: const SchedulingWindow.defaults(),
      );
      final orchestrator = buildOrchestrator();

      final result = await orchestrator.ensurePlannedFor(
        today,
        rng: Random(1),
      );

      expect(result, existing, reason: 'the existing plan is honored');
      expect(stateStore.writes, isEmpty, reason: 'no fresh draw written');
      expect(scheduler.scheduled, isEmpty, reason: 'nothing re-scheduled');
      expect(scheduler.cancelled, isEmpty);
      expect(stateStore.clearCount, 0);
    },
  );
}

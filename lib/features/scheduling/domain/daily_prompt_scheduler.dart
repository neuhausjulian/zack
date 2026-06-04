// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:zack/features/notifications/domain/notification_scheduler.dart';
import 'package:zack/features/scheduling/data/schedule_config_store.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';
import 'package:zack/features/scheduling/domain/pick_prompt_time.dart';

/// The plugin-free daily-loop orchestrator (D021/D023).
///
/// Wires the existing seams — [ScheduleConfigStore], [ScheduleStateStore] and
/// [NotificationScheduler] — into the once-per-day "plan today's prompt"
/// decision (R011). It imports only domain/data port files plus `dart:math`
/// and `flutter/foundation` (for [debugPrint]); no plugin, no Riverpod, so it
/// proves on the VM with no hardware.
///
/// The decision is honored end-to-end:
///   * generator-disable / spontaneous-only — when the configured window has
///     `generatorEnabled == false`, nothing is planned: any pending
///     notification is cancelled and the stored plan cleared.
///   * configurable fixed-end window — when the generator is on, the planned
///     minute-of-day is drawn from `[startMinuteOfDay, endMinuteOfDay)` by
///     [pickPromptTime], so moving the fixed-end shrinks/grows the planned
///     window.
///   * idempotent — if today is already planned (a stored [PlannedPrompt] whose
///     [PlannedPrompt.forDate] shares today's year/month/day), it is returned
///     unchanged without re-drawing or re-scheduling (MEM056).
class DailyPromptScheduler {
  /// Creates an orchestrator over the durable config/state stores and the
  /// notification scheduler. All three are project-owned ports, so this stays
  /// plugin-free and VM-fakeable.
  const DailyPromptScheduler({
    required ScheduleConfigStore configStore,
    required ScheduleStateStore stateStore,
    required NotificationScheduler notificationScheduler,
  })  : _configStore = configStore,
        _stateStore = stateStore,
        _notificationScheduler = notificationScheduler;
  // The three ports are stored in private fields while the constructor exposes
  // public named params (configStore/stateStore/notificationScheduler) for a
  // readable call site, mirroring the seam-injection style across this feature.
  // ignore_for_file: prefer_initializing_formals

  /// The default notification id used for the daily planned prompt. A single
  /// id so re-scheduling replaces the prior plan rather than stacking.
  static const int defaultNotificationId = 1001;

  /// Placeholder title for the planned prompt notification when none is passed.
  static const String defaultTitle = 'Time for a moment';

  /// Placeholder body for the planned prompt notification when none is passed.
  static const String defaultBody = 'Capture what you are doing right now.';

  final ScheduleConfigStore _configStore;
  final ScheduleStateStore _stateStore;
  final NotificationScheduler _notificationScheduler;

  /// Ensures today ([today]) has exactly one planned prompt, returning it (or
  /// null when the generator is disabled).
  ///
  /// Injecting [rng] (a `Random(seed)` in tests) keeps the draw reproducible;
  /// it defaults to a fresh `Random()`. [notificationId] defaults to
  /// [defaultNotificationId]; [title]/[body] default to the placeholder
  /// constants.
  ///
  /// debugPrints its per-run decision (generator-disabled→cancelled vs the
  /// planned instant + window bounds) so a future agent can localize why a day
  /// was or was not planned. The log holds only instants + booleans — no PII.
  Future<PlannedPrompt?> ensurePlannedFor(
    DateTime today, {
    Random? rng,
    int notificationId = defaultNotificationId,
    String title = defaultTitle,
    String body = defaultBody,
  }) async {
    final config = await _configStore.readConfig();

    if (!config.generatorEnabled) {
      await _notificationScheduler.cancel(notificationId);
      await _stateStore.clearPlanned();
      debugPrint(
        'DailyPromptScheduler: generator disabled (spontaneous-only) — '
        'cancelled notification $notificationId and cleared the plan for '
        '${_dayKey(today)}.',
      );
      return null;
    }

    final existing = await _stateStore.readPlanned();
    if (existing != null && _isSameDay(existing.forDate, today)) {
      debugPrint(
        'DailyPromptScheduler: ${_dayKey(today)} already planned at '
        '${existing.plannedAt} — honoring the existing plan (idempotent).',
      );
      return existing;
    }

    final instant = pickPromptTime(config, rng ?? Random(), today);
    // pickPromptTime only returns null when the generator is disabled, which we
    // handled above; with the generator on it always yields an instant.
    final plannedInstant = instant!;
    final planned = PlannedPrompt(plannedAt: plannedInstant, forDate: today);

    await _stateStore.writePlanned(planned);
    await _notificationScheduler.schedule(
      id: notificationId,
      at: plannedInstant,
      title: title,
      body: body,
    );

    debugPrint(
      'DailyPromptScheduler: planned ${_dayKey(today)} at $plannedInstant '
      '(window [${config.startMinuteOfDay}, ${config.endMinuteOfDay}) '
      'minutes-of-day) — scheduled notification $notificationId.',
    );
    return planned;
  }

  /// Whether [a] and [b] fall on the same calendar day (year/month/day).
  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// A stable `YYYY-MM-DD` key for [date], for the decision log.
  static String _dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

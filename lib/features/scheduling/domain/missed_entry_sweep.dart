// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

/// Rolls an unanswered scheduled prompt over into a neutral missed entry.
///
/// R010's scheduling clause (D021/D023): a prompt scheduled for a past day that
/// was never answered must become a neutral on-disk record — never an
/// alarm-red, never a silent gap. This is net-new domain logic; the neutral
/// on-disk shape (`frames:[]` + `missed:true`) and the `persistMissed` port
/// land in T01.
///
/// "Answered" is detected by the plan having been cleared: a successful
/// scheduled capture clears the planned prompt (T04). So a plan that is still
/// present for a past calendar day is, by definition, unanswered — there is no
/// other way for it to have survived. The today-still-live guard means an
/// unfired plan for the current day is left untouched; it is only rolled over
/// once the day it was drawn for has passed.
///
/// Plain Dart, plugin-free (imports only the two port files plus
/// `flutter/foundation` for [debugPrint]), so it proves on the VM against
/// in-memory/temp-tree fakes with no SAF/prefs/Riverpod.
class MissedEntrySweep {
  /// Creates a sweep that reads the planned prompt from [scheduleStateStore]
  /// and records misses through [entryRepository].
  const MissedEntrySweep({
    required this.scheduleStateStore,
    required this.entryRepository,
  });

  /// The port the planned prompt is read from and cleared through. The
  /// missed-entry record is written through its `persistMissed` member.
  final ScheduleStateStore scheduleStateStore;

  /// The port a rolled-over miss is recorded through via
  /// [EntryRepository.persistMissed].
  final EntryRepository entryRepository;

  /// Rolls a past unanswered plan over into a neutral missed entry, returning
  /// true when a miss was recorded and false when there was nothing to do.
  ///
  /// - No plan stored: returns false (nothing was ever planned).
  /// - Plan's [PlannedPrompt.forDate] is for today ([now]'s calendar date):
  ///   returns false (today is still live — the prompt may yet be answered).
  /// - Plan's [PlannedPrompt.forDate] is strictly before today: the prompt was
  ///   never answered (a successful scheduled capture would have cleared it),
  ///   so [EntryRepository.persistMissed] writes the neutral missed entry at
  ///   the planned instant, the plan is cleared, and true is returned.
  Future<bool> sweep(DateTime now) async {
    final planned = await scheduleStateStore.readPlanned();
    if (planned == null) {
      debugPrint('MissedEntrySweep: no plan stored, nothing to roll over.');
      return false;
    }

    final forDate = planned.forDate;
    final isForToday = forDate.year == now.year &&
        forDate.month == now.month &&
        forDate.day == now.day;
    if (isForToday) {
      debugPrint(
        'MissedEntrySweep: plan forDate $forDate is today, still live; '
        'no rollover.',
      );
      return false;
    }

    // forDate strictly before today: the plan survived past its day without
    // being cleared, so it was never answered. Record the neutral miss, then
    // clear the plan so it is not rolled over twice.
    await entryRepository.persistMissed(planned.plannedAt);
    await scheduleStateStore.clearPlanned();
    debugPrint(
      'MissedEntrySweep: rolled unanswered plan over to a missed entry '
      '(plannedAt ${planned.plannedAt}, forDate $forDate).',
    );
    return true;
  }
}

// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/scheduling/data/schedule_state_store.dart';

/// A hardware-free [ScheduleStateStore] for VM tests.
///
/// Holds the currently-planned prompt as an in-memory nullable value that
/// defaults to null (nothing planned), mirroring the port's null-on-empty
/// contract. Records every write so a test can assert what was persisted, and
/// exposes the current value as [planned] so a test can seed it before pumping.
class FakeScheduleStateStore implements ScheduleStateStore {
  /// Creates a fake whose stored plan starts at [planned] (default null,
  /// matching the null-on-empty contract).
  FakeScheduleStateStore({this.planned});

  /// The current in-memory plan, or null when nothing is planned.
  PlannedPrompt? planned;

  final List<PlannedPrompt> _writes = <PlannedPrompt>[];

  /// Every value passed to [writePlanned], in call order. Empty until a write.
  List<PlannedPrompt> get writes => List.unmodifiable(_writes);

  /// The number of times [clearPlanned] was called.
  int clearCount = 0;

  @override
  Future<PlannedPrompt?> readPlanned() async => planned;

  @override
  Future<void> writePlanned(PlannedPrompt planned) async {
    this.planned = planned;
    _writes.add(planned);
  }

  @override
  Future<void> clearPlanned() async {
    planned = null;
    clearCount++;
  }
}

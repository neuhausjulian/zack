// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

/// An immutable record of the currently-planned prompt.
///
/// [plannedAt] is the local instant the prompt is planned to fire; [forDate]
/// is the calendar date the plan was drawn for. [forDate] disambiguates "is
/// today already planned" — a process compares the stored [forDate] against the
/// current calendar date to decide whether to draw a fresh prompt or honor the
/// one already planned. Storing it explicitly (rather than deriving it from
/// [plannedAt]) keeps the "planned for which day" answer authoritative even if
/// the planned instant is later cleared or migrated.
@immutable
class PlannedPrompt {
  /// Creates a planned-prompt record for [plannedAt] drawn for calendar date
  /// [forDate].
  const PlannedPrompt({required this.plannedAt, required this.forDate});

  /// The local instant the prompt is planned to fire.
  final DateTime plannedAt;

  /// The calendar date the plan was drawn for. Used to answer "is today already
  /// planned" by comparing year/month/day against the current date.
  final DateTime forDate;

  @override
  bool operator ==(Object other) =>
      other is PlannedPrompt &&
      other.plannedAt == plannedAt &&
      other.forDate == forDate;

  @override
  int get hashCode => Object.hash(plannedAt, forDate);

  @override
  String toString() =>
      'PlannedPrompt(plannedAt: $plannedAt, forDate: $forDate)';
}

/// The seam for persisting and reading the currently-planned prompt.
///
/// S02/S03 read the planned instant and the date it was planned for through
/// this port so a process can tell whether today's prompt is already planned
/// (and honor it) versus drawing a fresh one. [readPlanned] returns null when
/// nothing has been planned yet; [clearPlanned] removes any stored plan.
///
/// Mirrors the `GeoTagPreferenceStore` seam discipline (D009/D016/MEM020): pure
/// Dart with no plugin import, so dependents are VM-fakeable. Unit tests supply
/// an in-memory fake while production resolves to the
/// `shared_preferences`-backed implementation via `scheduleStateStoreProvider`.
abstract interface class ScheduleStateStore {
  /// Returns the currently-planned prompt, or null when nothing is planned.
  Future<PlannedPrompt?> readPlanned();

  /// Durably persists [planned], overwriting any prior plan.
  Future<void> writePlanned(PlannedPrompt planned);

  /// Removes any stored plan, so a subsequent [readPlanned] returns null.
  Future<void> clearPlanned();
}

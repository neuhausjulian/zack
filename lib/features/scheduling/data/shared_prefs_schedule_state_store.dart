// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:shared_preferences/shared_preferences.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';

/// The production [ScheduleStateStore] backed by `shared_preferences`.
///
/// This is one of the only files in the app permitted to import
/// `package:shared_preferences` (D009/MEM020 single-plugin-import discipline,
/// mirroring `SharedPrefsGeoTagPreferenceStore`): it is the boundary where the
/// plugin's key/value API is translated into the project-owned seam, so the
/// scheduling domain and everything above it stay plugin-free and VM-fakeable.
///
/// Both instants are stored as ISO-8601 strings (via [DateTime.toIso8601String]
/// / [DateTime.parse]) under namespaced keys. A plan is "present" only when both
/// keys exist; if either is missing, [readPlanned] returns null and
/// [clearPlanned] removes both.
///
/// Not exercised by VM unit tests — those override `scheduleStateStoreProvider`
/// with an in-memory fake. It is wired into production via that provider and
/// proven on-device at milestone UAT (D006/MEM006: analyze-only in CI).
class SharedPrefsScheduleStateStore implements ScheduleStateStore {
  /// Creates the production store. Stateless; the plugin owns durable state.
  const SharedPrefsScheduleStateStore();

  static const String _plannedAtKey = 'zack.scheduling.planned.at';
  static const String _forDateKey = 'zack.scheduling.planned.for_date';

  @override
  Future<PlannedPrompt?> readPlanned() async {
    final prefs = await SharedPreferences.getInstance();
    final plannedAtRaw = prefs.getString(_plannedAtKey);
    final forDateRaw = prefs.getString(_forDateKey);
    if (plannedAtRaw == null || forDateRaw == null) return null;
    return PlannedPrompt(
      plannedAt: DateTime.parse(plannedAtRaw),
      forDate: DateTime.parse(forDateRaw),
    );
  }

  @override
  Future<void> writePlanned(PlannedPrompt planned) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_plannedAtKey, planned.plannedAt.toIso8601String());
    await prefs.setString(_forDateKey, planned.forDate.toIso8601String());
  }

  @override
  Future<void> clearPlanned() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_plannedAtKey);
    await prefs.remove(_forDateKey);
  }
}

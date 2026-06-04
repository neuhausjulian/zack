// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:shared_preferences/shared_preferences.dart';
import 'package:zack/features/scheduling/data/schedule_config_store.dart';
import 'package:zack/features/scheduling/domain/scheduling_window.dart';

/// The production [ScheduleConfigStore] backed by `shared_preferences`.
///
/// This is one of the only files in the app permitted to import
/// `package:shared_preferences` (D009/MEM020 single-plugin-import discipline,
/// mirroring `SharedPrefsGeoTagPreferenceStore`): it is the boundary where the
/// plugin's key/value API is translated into the project-owned seam, so the
/// scheduling domain and everything above it stay plugin-free and VM-fakeable.
///
/// The window is stored as three primitives (two ints + a bool) under
/// namespaced keys rather than a serialized blob, so the format stays
/// inspectable and each field round-trips losslessly. When no value has been
/// written, every getter returns null and [readConfig] falls back to the
/// matching [SchedulingWindow.defaults] field.
///
/// Not exercised by VM unit tests — those override
/// `scheduleConfigStoreProvider` with an in-memory fake. It is wired into
/// production via that provider and proven on-device at milestone UAT
/// (D006/MEM006: analyze-only in CI).
class SharedPrefsScheduleConfigStore implements ScheduleConfigStore {
  /// Creates the production store. Stateless; the plugin owns durable state.
  const SharedPrefsScheduleConfigStore();

  static const String _startKey = 'zack.scheduling.window.start';
  static const String _endKey = 'zack.scheduling.window.end';
  static const String _generatorEnabledKey =
      'zack.scheduling.window.generator_enabled';

  @override
  Future<SchedulingWindow> readConfig() async {
    final prefs = await SharedPreferences.getInstance();
    const defaults = SchedulingWindow.defaults();
    return SchedulingWindow(
      startMinuteOfDay: prefs.getInt(_startKey) ?? defaults.startMinuteOfDay,
      endMinuteOfDay: prefs.getInt(_endKey) ?? defaults.endMinuteOfDay,
      generatorEnabled:
          prefs.getBool(_generatorEnabledKey) ?? defaults.generatorEnabled,
    );
  }

  @override
  Future<void> writeConfig(SchedulingWindow window) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_startKey, window.startMinuteOfDay);
    await prefs.setInt(_endKey, window.endMinuteOfDay);
    await prefs.setBool(_generatorEnabledKey, window.generatorEnabled);
  }
}

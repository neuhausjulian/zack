// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/scheduling/domain/scheduling_window.dart';

/// The seam for reading and writing the durable [SchedulingWindow] config.
///
/// S02/S03 read the configured window (start/end minute-of-day and the
/// generator-enabled flag) through this port to decide when today's prompt may
/// be planned; nothing else owns that durable config. The default is
/// [SchedulingWindow.defaults] (09:00-22:00, generator on): when no value has
/// ever been written, [readConfig] resolves to those defaults, so a fresh
/// install schedules inside the default window.
///
/// Mirrors the `GeoTagPreferenceStore` seam discipline (D009/D016/MEM020): the
/// interface is pure Dart with no plugin import, so everything that depends on
/// it is VM-fakeable — unit tests supply an in-memory fake while production
/// resolves to the `shared_preferences`-backed implementation via
/// `scheduleConfigStoreProvider`.
abstract interface class ScheduleConfigStore {
  /// Returns the persisted scheduling window, defaulting to
  /// [SchedulingWindow.defaults] when no value has been written yet.
  Future<SchedulingWindow> readConfig();

  /// Durably persists [window], overwriting any prior config.
  Future<void> writeConfig(SchedulingWindow window);
}

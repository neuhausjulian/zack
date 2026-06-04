// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/scheduling/data/schedule_config_store.dart';
import 'package:zack/features/scheduling/domain/scheduling_window.dart';

/// A hardware-free [ScheduleConfigStore] for VM tests.
///
/// Holds the scheduling window as an in-memory value that defaults to
/// [SchedulingWindow.defaults], mirroring the port's default-on-empty contract.
/// Records every write so a test can assert what was persisted, and exposes the
/// current value as [config] so a test can seed it before pumping.
class FakeScheduleConfigStore implements ScheduleConfigStore {
  /// Creates a fake whose stored config starts at [config] (default
  /// [SchedulingWindow.defaults], matching the default-on-empty contract).
  FakeScheduleConfigStore({SchedulingWindow? config})
      : config = config ?? const SchedulingWindow.defaults();

  /// The current in-memory config. Defaults to [SchedulingWindow.defaults].
  SchedulingWindow config;

  final List<SchedulingWindow> _writes = <SchedulingWindow>[];

  /// Every value passed to [writeConfig], in call order. Empty until a write.
  List<SchedulingWindow> get writes => List.unmodifiable(_writes);

  @override
  Future<SchedulingWindow> readConfig() async => config;

  @override
  Future<void> writeConfig(SchedulingWindow window) async {
    config = window;
    _writes.add(window);
  }
}

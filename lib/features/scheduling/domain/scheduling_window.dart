// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// The daily window inside which a random "human time" prompt may be planned.
///
/// Plain immutable value type (freezed-free, mirroring the `PersistedEntry` /
/// `EntryJsonData` style in entry_repository.dart / entry_json.dart) so the
/// scheduling core stays readable without codegen and proves on the VM with no
/// plugin import. It is the configuration the deterministic picker consumes:
/// `pickPromptTime` draws a minute-of-day uniformly from
/// `[startMinuteOfDay, endMinuteOfDay)` on the target date.
///
/// Times are expressed as minutes since local midnight (0..1440), so 09:00 is
/// 540 and 22:00 is 1320. [endMinuteOfDay] is the configurable fixed-end
/// (FR/roadmap): moving it shrinks or grows the window's tail. Setting
/// [generatorEnabled] to false is the spontaneous-only / generator-disable mode
/// — no prompt is planned and the picker returns null.
class SchedulingWindow {
  /// Creates a window spanning `[startMinuteOfDay, endMinuteOfDay)` minutes of
  /// the local day, with the random generator on or off per [generatorEnabled].
  const SchedulingWindow({
    this.startMinuteOfDay = _defaultStart,
    this.endMinuteOfDay = _defaultEnd,
    this.generatorEnabled = true,
  });

  /// The default window: 09:00-22:00 with the random generator enabled.
  const SchedulingWindow.defaults()
      : startMinuteOfDay = _defaultStart,
        endMinuteOfDay = _defaultEnd,
        generatorEnabled = true;

  static const int _defaultStart = 9 * 60; // 09:00 -> 540
  static const int _defaultEnd = 22 * 60; // 22:00 -> 1320

  /// Inclusive lower bound of the window, in minutes since local midnight.
  ///
  /// Defaults to 540 (09:00). A planned prompt's minute-of-day is never earlier
  /// than this.
  final int startMinuteOfDay;

  /// Exclusive upper bound of the window, in minutes since local midnight — the
  /// configurable fixed-end.
  ///
  /// Defaults to 1320 (22:00). A planned prompt's minute-of-day is always
  /// strictly less than this, so the last drawable minute is
  /// `endMinuteOfDay - 1`.
  final int endMinuteOfDay;

  /// Whether the random-time generator is on.
  ///
  /// When false the window is in spontaneous-only / generator-disable mode and
  /// the picker plans nothing (returns null). When true the picker draws a
  /// minute uniformly inside the window.
  final bool generatorEnabled;

  /// Whether this window can produce a draw.
  ///
  /// With the generator on, the window must be non-empty
  /// (`startMinuteOfDay < endMinuteOfDay`). With the generator off no draw is
  /// taken, so the bounds are not constrained and the window is always valid.
  bool get isValid =>
      !generatorEnabled || startMinuteOfDay < endMinuteOfDay;
}

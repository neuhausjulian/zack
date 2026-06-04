// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:math';

import 'package:zack/features/scheduling/domain/scheduling_window.dart';

/// Picks the planned "human time" prompt instant for [date] inside [window].
///
/// The deterministic heart of M004 (R001): given an injected [rng] it draws a
/// minute-of-day uniformly from `[window.startMinuteOfDay,
/// window.endMinuteOfDay)` and returns a local [DateTime] on the SAME calendar
/// day as [date] (sharing its year/month/day) with that hour and minute and
/// zero seconds/millis. "Human time" means minute resolution — the prompt lands
/// on a whole minute within the window.
///
/// Injecting [rng] (a `Random(seed)` in tests) keeps the pick reproducible and
/// hardware-free (R005): the same seed and inputs always yield the same
/// instant.
///
/// Returns null when [window] is in spontaneous-only / generator-disable mode
/// (`window.generatorEnabled == false`): no prompt is planned.
///
/// Throws [ArgumentError] when the generator is enabled but the window is
/// invalid (`startMinuteOfDay >= endMinuteOfDay`), since an empty window has no
/// minute to draw.
DateTime? pickPromptTime(SchedulingWindow window, Random rng, DateTime date) {
  if (!window.generatorEnabled) {
    return null;
  }
  if (!window.isValid) {
    throw ArgumentError.value(
      window,
      'window',
      'SchedulingWindow is empty: startMinuteOfDay '
          '(${window.startMinuteOfDay}) must be < endMinuteOfDay '
          '(${window.endMinuteOfDay}) when the generator is enabled',
    );
  }

  final span = window.endMinuteOfDay - window.startMinuteOfDay;
  final minuteOfDay = rng.nextInt(span) + window.startMinuteOfDay;
  final hour = minuteOfDay ~/ 60;
  final minute = minuteOfDay % 60;

  return DateTime(date.year, date.month, date.day, hour, minute);
}

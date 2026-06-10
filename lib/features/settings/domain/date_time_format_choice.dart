// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// The user-selectable clock format for rendered times (S02/M006).
///
/// [system] defers to the device's 24h/12h setting; [hour24] and [hour12]
/// force a fixed clock regardless of the platform locale. Pure Dart -- no
/// plugin import -- so the formatter and the settings controller above it stay
/// VM-fakeable.
enum TimeFormatChoice {
  /// Follow the device's 24-hour vs AM/PM setting.
  system,

  /// Force a 24-hour clock (e.g. 13:05).
  hour24,

  /// Force a 12-hour AM/PM clock (e.g. 1:05 PM).
  hour12,
}

/// The user-selectable calendar-date format for rendered dates (S02/M006).
///
/// [system] uses the locale's default medium-date pattern; the explicit
/// variants force a fixed field order independent of locale.
enum DateFormatChoice {
  /// Locale-default medium date (e.g. yMMMd).
  system,

  /// Year-month-day (e.g. 2026-06-10).
  ymd,

  /// Day-month-year (e.g. 10.06.2026).
  dmy,

  /// Month-day-year (e.g. 06/10/2026).
  mdy,
}

/// The stable persistence token for each [TimeFormatChoice].
///
/// Tokens -- not enum names or indices -- are what the store writes, so the
/// on-disk representation survives enum reordering or renames.
extension TimeFormatChoiceToken on TimeFormatChoice {
  /// The durable string written to storage for this choice.
  String get token => switch (this) {
        TimeFormatChoice.system => 'system',
        TimeFormatChoice.hour24 => '24h',
        TimeFormatChoice.hour12 => '12h',
      };
}

/// The stable persistence token for each [DateFormatChoice].
extension DateFormatChoiceToken on DateFormatChoice {
  /// The durable string written to storage for this choice.
  String get token => switch (this) {
        DateFormatChoice.system => 'system',
        DateFormatChoice.ymd => 'ymd',
        DateFormatChoice.dmy => 'dmy',
        DateFormatChoice.mdy => 'mdy',
      };
}

/// Parses a persisted token back into a [TimeFormatChoice].
///
/// Any unknown or absent token resolves to [TimeFormatChoice.system] -- the
/// safe default for a fresh install or a forward-incompatible value.
TimeFormatChoice timeFormatChoiceFromToken(String? token) => switch (token) {
      '24h' => TimeFormatChoice.hour24,
      '12h' => TimeFormatChoice.hour12,
      _ => TimeFormatChoice.system,
    };

/// Parses a persisted token back into a [DateFormatChoice].
///
/// Any unknown or absent token resolves to [DateFormatChoice.system].
DateFormatChoice dateFormatChoiceFromToken(String? token) => switch (token) {
      'ymd' => DateFormatChoice.ymd,
      'dmy' => DateFormatChoice.dmy,
      'mdy' => DateFormatChoice.mdy,
      _ => DateFormatChoice.system,
    };

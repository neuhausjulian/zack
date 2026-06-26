// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/settings/domain/date_time_format_choice.dart';

/// The seam for the persisted date/time format preferences (S02/M006).
///
/// Owns the two durable choices the diary calendar and day-detail render sites
/// consult to format dates and times: the clock format ([TimeFormatChoice])
/// and the date field order ([DateFormatChoice]). Both default to `system`
/// when no value has ever been written, so a fresh install follows the locale.
///
/// Mirrors the `GeoTagPreferenceStore` seam discipline (D009/D016): the
/// interface is pure Dart importing only the domain enums (no plugin), so the
/// settings controller that depends on it is VM-fakeable. Unit tests supply an
/// in-memory fake while production resolves to the `shared_preferences`-backed
/// implementation via `dateTimeFormatPreferenceStoreProvider`.
abstract interface class DateTimeFormatPreferenceStore {
  /// Returns the persisted clock format, defaulting to
  /// [TimeFormatChoice.system] when no value has been written yet.
  Future<TimeFormatChoice> readTimeFormat();

  /// Durably persists [choice] as the clock format, overwriting any prior.
  Future<void> writeTimeFormat(TimeFormatChoice choice);

  /// Returns the persisted date format, defaulting to
  /// [DateFormatChoice.system] when no value has been written yet.
  Future<DateFormatChoice> readDateFormat();

  /// Durably persists [choice] as the date format, overwriting any prior.
  Future<void> writeDateFormat(DateFormatChoice choice);
}

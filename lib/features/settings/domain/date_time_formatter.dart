// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:intl/intl.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';

/// Renders [instant] as a time string honoring the user's [choice].
///
/// Uses intl [DateFormat] skeletons -- never manual padding/concatenation -- so
/// the AM/PM marker and field separators follow [locale]. [systemUses24h] is
/// the device clock setting, consulted only when [choice] is
/// [TimeFormatChoice.system]:
///   hour24  -> DateFormat.Hm  (e.g. 13:05)
///   hour12  -> DateFormat.jm  (e.g. 1:05 PM)
///   system  -> Hm if [systemUses24h] else jm
///
/// Pure: imports `package:intl` only -- no shared_preferences, no BuildContext.
String formatTime(
  DateTime instant, {
  required TimeFormatChoice choice,
  required String locale,
  required bool systemUses24h,
}) {
  final use24h = switch (choice) {
    TimeFormatChoice.hour24 => true,
    TimeFormatChoice.hour12 => false,
    TimeFormatChoice.system => systemUses24h,
  };
  final format = use24h ? DateFormat.Hm(locale) : DateFormat.jm(locale);
  return format.format(instant);
}

/// Renders [instant] as a date string honoring the user's [choice].
///
/// Explicit choices map to fixed field-order skeletons; the `system` choice
/// uses the locale's default medium date pattern:
///   ymd    -> yyyy-MM-dd  (e.g. 2026-06-10)
///   dmy    -> dd.MM.yyyy  (e.g. 10.06.2026)
///   mdy    -> MM/dd/yyyy  (e.g. 06/10/2026)
///   system -> DateFormat.yMMMd(locale)
///
/// Pure: imports `package:intl` only.
String formatDate(
  DateTime instant, {
  required DateFormatChoice choice,
  required String locale,
}) {
  final format = switch (choice) {
    DateFormatChoice.ymd => DateFormat('yyyy-MM-dd', locale),
    DateFormatChoice.dmy => DateFormat('dd.MM.yyyy', locale),
    DateFormatChoice.mdy => DateFormat('MM/dd/yyyy', locale),
    DateFormatChoice.system => DateFormat.yMMMd(locale),
  };
  return format.format(instant);
}

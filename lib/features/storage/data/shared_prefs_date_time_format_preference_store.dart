// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:shared_preferences/shared_preferences.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store.dart';

/// The production [DateTimeFormatPreferenceStore] backed by
/// `shared_preferences`.
///
/// One of the only files in the app permitted to import
/// `package:shared_preferences` (D009/MEM020 single-plugin-import discipline,
/// mirroring `SharedPrefsGeoTagPreferenceStore`): it is the boundary where the
/// plugin's key/value API is translated into the project-owned seam, so the
/// settings controller and the render sites above it stay plugin-free and
/// VM-fakeable.
///
/// Persists the stable enum tokens (not names/indices); an absent or unknown
/// token parses back to the `system` default. Not exercised by VM unit tests --
/// those override `dateTimeFormatPreferenceStoreProvider` with an in-memory
/// fake. Proven on-device at milestone UAT (D006/MEM006: analyze-only in CI).
class SharedPrefsDateTimeFormatPreferenceStore
    implements DateTimeFormatPreferenceStore {
  /// Creates the production store. Stateless; the plugin owns durable state.
  const SharedPrefsDateTimeFormatPreferenceStore();

  /// The namespaced key under which the clock-format token is stored.
  static const String _timeFormatKey = 'zack.settings.time_format';

  /// The namespaced key under which the date-format token is stored.
  static const String _dateFormatKey = 'zack.settings.date_format';

  @override
  Future<TimeFormatChoice> readTimeFormat() async {
    final prefs = await SharedPreferences.getInstance();
    return timeFormatChoiceFromToken(prefs.getString(_timeFormatKey));
  }

  @override
  Future<void> writeTimeFormat(TimeFormatChoice choice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_timeFormatKey, choice.token);
  }

  @override
  Future<DateFormatChoice> readDateFormat() async {
    final prefs = await SharedPreferences.getInstance();
    return dateFormatChoiceFromToken(prefs.getString(_dateFormatKey));
  }

  @override
  Future<void> writeDateFormat(DateFormatChoice choice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dateFormatKey, choice.token);
  }
}

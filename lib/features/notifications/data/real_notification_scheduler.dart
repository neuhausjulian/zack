// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:zack/features/notifications/domain/notification_scheduler.dart';

/// The production [NotificationScheduler] adapter over
/// `flutter_local_notifications` + `timezone`.
///
/// This is the ONLY file in the app permitted to import
/// `package:flutter_local_notifications` and `package:timezone` (D020/MEM023):
/// it is the boundary where the plugin's scheduling API, `TZDateTime`, and tap
/// callback are translated into the project-owned [NotificationScheduler] seam,
/// so the scheduling/notification core and domain stay plugin-free and
/// VM-testable. `seam_discipline_test` is the automated proof of that
/// confinement.
///
/// Not exercised by VM unit tests — those override
/// `notificationSchedulerProvider` with a `FakeNotificationScheduler`. It is
/// wired into production via that provider and proven on-device at milestone
/// UAT (D006/MEM006: analyze-only in CI, no emulator). Live delivery and boot
/// reschedule are on-device UAT, not VM-proven.
///
/// Observability: [initialize] debugPrints the requested-vs-granted
/// POST_NOTIFICATIONS outcome and whether scheduling will run in exact or
/// inexact mode, and [schedule] debugPrints the per-call mode chosen, so a
/// future agent can read logcat to tell why a prompt fired late or not at all
/// (slice verification contract). Payloads carry only the constant `/capture`
/// route — no secrets or PII cross the seam.
class RealNotificationScheduler implements NotificationScheduler {
  /// Creates the production adapter wrapping [_plugin] (defaulting to a fresh
  /// `FlutterLocalNotificationsPlugin`). The adapter is single-use per app run;
  /// call [initialize] once before scheduling.
  RealNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// The Android notification channel the daily prompt is posted on. A stable
  /// id so re-scheduling reuses the same user-visible channel.
  static const String _channelId = 'zack_daily_prompt';

  /// Human-readable channel name shown in Android's per-channel settings.
  static const String _channelName = 'Daily capture prompt';

  /// Channel description shown in Android's per-channel settings.
  static const String _channelDescription =
      'The once-a-day reminder to capture your diary entry.';

  /// The Android launcher icon used as the notification's small icon.
  static const String _androidIcon = '@mipmap/ic_launcher';

  final FlutterLocalNotificationsPlugin _plugin;

  /// Broadcasts tap payloads to the composition root. Broadcast (not single
  /// subscription) so the root may attach late without losing the stream.
  final StreamController<NotificationTapPayload> _taps =
      StreamController<NotificationTapPayload>.broadcast();

  /// Whether the timezone database has been loaded and the plugin initialized.
  bool _initialized = false;

  /// The schedule mode chosen at [initialize] time based on exact-alarm
  /// permission: [AndroidScheduleMode.exactAllowWhileIdle] when exact alarms
  /// are granted, else [AndroidScheduleMode.inexactAllowWhileIdle] (Android 14
  /// graceful-degrade, D020).
  AndroidScheduleMode _scheduleMode =
      AndroidScheduleMode.inexactAllowWhileIdle;

  @override
  Stream<NotificationTapPayload> get taps => _taps.stream;

  /// Initializes the plugin and timezone database, requests
  /// POST_NOTIFICATIONS, and resolves exact-vs-inexact schedule mode.
  ///
  /// Must run once before [schedule]. Idempotent — a second call is a no-op.
  /// debugPrints the requested-vs-granted permission outcome and the chosen
  /// schedule mode (observability).
  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings(_androidIcon),
    );
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onTap,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    // Request POST_NOTIFICATIONS (Android 13+). Null means the host platform is
    // not Android (the adapter is Android-only) or the API is unavailable.
    final granted = await android?.requestNotificationsPermission();
    debugPrint(
      'RealNotificationScheduler: POST_NOTIFICATIONS requested -> '
      'granted=$granted',
    );

    // Attempt exact alarms; on denial fall back to inexact (Android 14, D020).
    // canScheduleExactNotifications reflects the SCHEDULE_EXACT_ALARM grant;
    // requestExactAlarmsPermission opens the system toggle when not granted.
    var canExact = await android?.canScheduleExactNotifications() ?? false;
    if (!canExact) {
      final requested = await android?.requestExactAlarmsPermission();
      canExact = requested ?? false;
    }
    _scheduleMode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    debugPrint(
      'RealNotificationScheduler: exact-alarm granted=$canExact -> '
      'scheduleMode=${_scheduleMode.name}',
    );

    _initialized = true;
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();

    final scheduledDate = tz.TZDateTime.from(at, tz.local);

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: _androidIcon,
    );

    debugPrint(
      'RealNotificationScheduler: scheduling id=$id at=$scheduledDate '
      'mode=${_scheduleMode.name}',
    );
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: _scheduleMode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      // The deep-link route is a constant string, never user data (slice
      // verification: no secrets/PII cross the seam).
      payload: NotificationTapPayload.captureRoute,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);

  /// Bridges the plugin's tap callback onto the port's [taps] stream.
  ///
  /// Parses the response payload into a [NotificationTapPayload]; an absent
  /// payload defaults to the `/capture` route so a tapped prompt still opens
  /// the capture flow.
  void _onTap(NotificationResponse response) {
    final route = response.payload;
    _taps.add(
      route == null || route.isEmpty
          ? const NotificationTapPayload()
          : NotificationTapPayload(route: route),
    );
  }

  /// Releases the broadcast tap stream. Called when the adapter is torn down.
  Future<void> dispose() => _taps.close();
}

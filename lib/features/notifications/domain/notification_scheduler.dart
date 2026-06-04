// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/foundation.dart';

/// The payload delivered when a scheduled notification is tapped.
///
/// Carries the deep-link [route] the app should navigate to in response to the
/// tap. The route is a constant string — never user data — so the payload
/// crossing the seam holds no secrets or PII (slice verification contract). The
/// default is the `/capture` route so a tapped prompt opens the capture flow.
@immutable
class NotificationTapPayload {
  /// Creates a tap payload targeting [route], defaulting to `/capture`.
  const NotificationTapPayload({this.route = captureRoute});

  /// The default deep-link route a tapped prompt opens.
  static const String captureRoute = '/capture';

  /// The go_router deep-link route the tap should navigate to. A constant
  /// string, not user data — safe to log for diagnosis.
  final String route;

  @override
  bool operator ==(Object other) =>
      other is NotificationTapPayload && other.route == route;

  @override
  int get hashCode => route.hashCode;

  @override
  String toString() => 'NotificationTapPayload(route: $route)';
}

/// The app-level port the scheduling core drives to schedule, cancel, and react
/// to local notifications.
///
/// This is a project-owned seam (D020/D022), deliberately NOT the
/// `flutter_local_notifications` plugin's own types: it imports no plugin
/// package (only `dart:async`), so the scheduling/notification core stays
/// plugin-free and VM-testable. A real adapter (later task) implements this
/// interface on top of the plugin + `timezone`; VM tests fake-override it with
/// an in-memory implementation. This mirrors the `CameraPlatform` (D009/MEM020)
/// and `ScheduleConfigStore`/`ScheduleStateStore` (D009/D016/MEM020) seam
/// discipline so live delivery + boot reschedule stay on-device UAT while the
/// rest of the slice is fake-proven.
abstract interface class NotificationScheduler {
  /// Schedules a single notification identified by [id] to fire at the local
  /// instant [at], showing [title] and [body].
  ///
  /// Scheduling the same [id] again replaces the prior schedule. The real
  /// adapter logs (debugPrint) the requested-vs-granted permission outcome and
  /// whether it scheduled in exact or inexact mode so a future agent can tell
  /// from logcat why a prompt fired late or not at all.
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  });

  /// Cancels the notification previously scheduled with [id]. A no-op when no
  /// such notification is pending.
  Future<void> cancel(int id);

  /// Emits a [NotificationTapPayload] each time a scheduled notification is
  /// tapped.
  ///
  /// The composition root listens to this to route the tap to the payload's
  /// deep-link [NotificationTapPayload.route] (proven reachable from the root
  /// in VM tests). The real adapter bridges the plugin's tap callback onto this
  /// stream; the fake injects synthetic taps.
  Stream<NotificationTapPayload> get taps;
}

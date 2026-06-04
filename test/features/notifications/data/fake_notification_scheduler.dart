// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:zack/features/notifications/domain/notification_scheduler.dart';

/// One recorded [NotificationScheduler.schedule] call.
///
/// Captures every argument so a VM test can assert exactly what was scheduled.
class ScheduledNotification {
  /// Creates a record of a schedule call.
  const ScheduledNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  /// The notification id.
  final int id;

  /// The local instant the notification was scheduled to fire.
  final DateTime at;

  /// The notification title.
  final String title;

  /// The notification body.
  final String body;

  @override
  String toString() => 'ScheduledNotification(id: $id, at: $at, '
      'title: $title, body: $body)';
}

/// A hardware-free, plugin-free [NotificationScheduler] for VM tests.
///
/// Records every [schedule] call into [scheduled] and every [cancel] id into
/// [cancelled] so a test can assert what was scheduled and cancelled. Exposes
/// [injectTap] to emit a synthetic [NotificationTapPayload] onto [taps] (as the
/// real adapter would on a real tap) and remembers it as [lastTap] so a test
/// can assert the tap routed without racing the stream.
class FakeNotificationScheduler implements NotificationScheduler {
  final List<ScheduledNotification> _scheduled = <ScheduledNotification>[];
  final List<int> _cancelled = <int>[];
  final StreamController<NotificationTapPayload> _taps =
      StreamController<NotificationTapPayload>.broadcast();

  /// Every [schedule] call, in call order.
  List<ScheduledNotification> get scheduled => List.unmodifiable(_scheduled);

  /// Every id passed to [cancel], in call order.
  List<int> get cancelled => List.unmodifiable(_cancelled);

  /// The most recently injected tap payload, or null before any [injectTap].
  NotificationTapPayload? lastTap;

  @override
  Stream<NotificationTapPayload> get taps => _taps.stream;

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    _scheduled.add(
      ScheduledNotification(id: id, at: at, title: title, body: body),
    );
  }

  @override
  Future<void> cancel(int id) async {
    _cancelled.add(id);
  }

  /// Emits a synthetic tap, simulating the user tapping a delivered
  /// notification. Defaults to the `/capture` payload; remembered as [lastTap].
  void injectTap([
    NotificationTapPayload payload = const NotificationTapPayload(),
  ]) {
    lastTap = payload;
    _taps.add(payload);
  }

  /// Closes the underlying tap stream. Call from a test tearDown.
  Future<void> dispose() => _taps.close();
}

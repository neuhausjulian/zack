// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/notifications/data/real_notification_scheduler.dart';
import 'package:zack/features/notifications/domain/notification_scheduler.dart';

part 'notification_scheduler_provider.g.dart';

/// The injection seam for the [NotificationScheduler] the scheduling core
/// drives to schedule, cancel, and react to local notifications.
///
/// Mirrors `scheduleStateStoreProvider` (D009/D020): production resolves to the
/// `flutter_local_notifications`-backed [RealNotificationScheduler], while unit
/// tests override it with an in-memory `FakeNotificationScheduler` via
/// `notificationSchedulerProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM. The composition root calls `initialize()` on the real
/// adapter and listens to its `taps` stream to route the notification-tap to
/// the `/capture` deep-link.
@riverpod
NotificationScheduler notificationScheduler(Ref ref) =>
    RealNotificationScheduler();

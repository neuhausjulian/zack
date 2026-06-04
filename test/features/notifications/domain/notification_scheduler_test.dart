// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/notifications/domain/notification_scheduler.dart';

import '../data/fake_notification_scheduler.dart';

void main() {
  group('NotificationTapPayload', () {
    test('defaults its route to /capture', () {
      expect(const NotificationTapPayload().route, '/capture');
      expect(NotificationTapPayload.captureRoute, '/capture');
    });

    test('value equality compares on route', () {
      expect(
        const NotificationTapPayload(route: '/x'),
        const NotificationTapPayload(route: '/x'),
      );
      expect(
        const NotificationTapPayload(),
        isNot(const NotificationTapPayload(route: '/other')),
      );
    });
  });

  group('FakeNotificationScheduler', () {
    late FakeNotificationScheduler scheduler;

    setUp(() => scheduler = FakeNotificationScheduler());
    tearDown(() => scheduler.dispose());

    test('schedule() records the call args', () async {
      final at = DateTime(2026, 6, 4, 9, 30);
      await scheduler.schedule(
        id: 7,
        at: at,
        title: 'Time for your photo',
        body: 'Tap to capture today.',
      );

      expect(scheduler.scheduled, hasLength(1));
      final recorded = scheduler.scheduled.single;
      expect(recorded.id, 7);
      expect(recorded.at, at);
      expect(recorded.title, 'Time for your photo');
      expect(recorded.body, 'Tap to capture today.');
    });

    test('cancel() records the id', () async {
      await scheduler.cancel(7);
      await scheduler.cancel(9);

      expect(scheduler.cancelled, [7, 9]);
    });

    test('injectTap() emits a NotificationTapPayload routing to /capture',
        () async {
      final emitted = expectLater(
        scheduler.taps,
        emits(const NotificationTapPayload()),
      );

      scheduler.injectTap();

      await emitted;
      expect(scheduler.lastTap, isNotNull);
      expect(scheduler.lastTap!.route, '/capture');
    });
  });
}

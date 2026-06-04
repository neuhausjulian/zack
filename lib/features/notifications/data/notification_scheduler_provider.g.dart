// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_scheduler_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(notificationScheduler)
final notificationSchedulerProvider = NotificationSchedulerProvider._();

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

final class NotificationSchedulerProvider
    extends
        $FunctionalProvider<
          NotificationScheduler,
          NotificationScheduler,
          NotificationScheduler
        >
    with $Provider<NotificationScheduler> {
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
  NotificationSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSchedulerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSchedulerHash();

  @$internal
  @override
  $ProviderElement<NotificationScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationScheduler create(Ref ref) {
    return notificationScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationScheduler>(value),
    );
  }
}

String _$notificationSchedulerHash() =>
    r'30195e99bf3235484fa9a55a780478881950ebf5';

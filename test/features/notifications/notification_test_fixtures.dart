import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopflow/features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import 'package:shopflow/features/notifications/data/sources/demo_notifications.dart';
import 'package:shopflow/features/notifications/domain/entities/demo_notification.dart';
import 'package:shopflow/features/notifications/domain/entities/notification_tap.dart';
import 'package:shopflow/features/notifications/domain/services/system_notification_gateway.dart';

class FakeSystemNotifications implements SystemNotificationGateway {
  bool permissionGranted = true;
  bool failInitialize = false;
  bool failShow = false;
  bool failCancel = false;
  int permissionRequests = 0;
  int initializations = 0;
  int disposals = 0;
  NotificationTap? launchTap;
  void Function(NotificationTap)? onTap;
  final shown = <DemoNotification>[];
  final cancelled = <int>[];
  Completer<void>? showGate;
  final showStarted = Completer<void>();
  Completer<void>? cancelGate;
  final cancelStarted = Completer<void>();

  @override
  Future<NotificationTap?> initialize(
    void Function(NotificationTap) onTap,
  ) async {
    initializations++;
    if (failInitialize) throw StateError('platform unavailable');
    this.onTap = onTap;
    return launchTap;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> show(DemoNotification item) async {
    if (!showStarted.isCompleted) showStarted.complete();
    await showGate?.future;
    if (failShow) throw StateError('system show failed');
    shown.add(item);
  }

  @override
  Future<void> cancel(int id) async {
    if (!cancelStarted.isCompleted) cancelStarted.complete();
    await cancelGate?.future;
    if (failCancel) throw StateError('system cancellation failed');
    cancelled.add(id);
  }

  @override
  void dispose() {
    disposals++;
    onTap = null;
  }
}

/// Explicit pre-existing history for regression tests, not new runtime receipts.
Future<void> seedNotificationHistory(SharedPreferencesAsync preferences) async {
  final repository = SharedPreferencesNotificationRepository(
    preferences: preferences,
  );
  for (var i = 0; i < demoNotifications.length; i++) {
    final item = demoNotifications[i];
    await repository.receive(
      DemoNotification(
        id: item.id,
        type: item.type,
        title: item.title,
        message: item.message,
        timestamp: item.timestamp,
        destination: item.destination,
        recipientUserId: item.recipientUserId,
        systemId: i + 1,
      ),
    );
  }
}

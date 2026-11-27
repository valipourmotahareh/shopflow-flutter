import '../entities/demo_notification.dart';
import '../entities/notification_tap.dart';

/// The platform boundary exists to test permission, receipt and tap handling
/// without invoking Android/iOS plugins from business/state logic.
abstract interface class SystemNotificationGateway {
  Future<NotificationTap?> initialize(void Function(NotificationTap) onTap);
  Future<bool> requestPermission();
  Future<void> show(DemoNotification notification);
  Future<void> cancel(int systemId);
  void dispose();
}

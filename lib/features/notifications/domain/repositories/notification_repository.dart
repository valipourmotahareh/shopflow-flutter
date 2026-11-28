import '../entities/demo_notification.dart';

abstract interface class NotificationRepository {
  Future<List<DemoNotification>> load(String? userId);
  Future<DemoNotification> deliverDemo(
    DemoNotificationType type, {
    String? userId,
  });
  Future<bool> receive(DemoNotification notification);
  Future<void> markRead(String id, String? userId);
  Future<List<int>> privateSystemIdsExcept(String? userId);
}

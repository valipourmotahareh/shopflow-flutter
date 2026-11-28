import '../../domain/entities/demo_notification.dart';
import 'demo_notifications.dart';

/// Content and IDs are deterministic for the inputs. Receipt time is injected,
/// rather than pretending that a fixed template timestamp is a new arrival.
final class MockNotificationSource {
  const MockNotificationSource();

  DemoNotification create(
    DemoNotificationType type, {
    required int sequence,
    required DateTime receivedAt,
    String? userId,
  }) {
    final template = demoNotifications.singleWhere((item) => item.type == type);
    final notification = DemoNotification(
      id: 'demo-${type.name}-${sequence.toString().padLeft(3, '0')}',
      systemId: sequence,
      type: type,
      title: template.title,
      message: template.message,
      timestamp: receivedAt.toUtc(),
      destination: template.destination,
      recipientUserId: type == DemoNotificationType.account ? userId : null,
    );
    notification.validateDelivery();
    return notification;
  }
}

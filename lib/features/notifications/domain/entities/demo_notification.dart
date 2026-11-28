import 'package:equatable/equatable.dart';

import '../../../../core/navigation/app_destination.dart';

enum DemoNotificationType { product, general, account }

final class DemoNotification extends Equatable {
  const DemoNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.destination,
    this.recipientUserId,
    this.systemId,
    this.isRead = false,
  });

  final String id;
  final DemoNotificationType type;
  final String title;
  final String message;
  final DateTime timestamp;
  final AppDestination destination;
  final String? recipientUserId;
  final int? systemId;
  final bool isRead;

  DemoNotification markRead() => DemoNotification(
    id: id,
    type: type,
    title: title,
    message: message,
    timestamp: timestamp,
    destination: destination,
    recipientUserId: recipientUserId,
    systemId: systemId,
    isRead: true,
  );

  void validateDelivery() {
    final platformId = systemId;
    final owner = recipientUserId;
    if (id.isEmpty ||
        id.length > 200 ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(id) ||
        title.trim().isEmpty ||
        message.trim().isEmpty ||
        platformId == null ||
        platformId < 1 ||
        platformId > 2147483646 ||
        (type == DemoNotificationType.account &&
            (owner == null || owner.trim().isEmpty)) ||
        (type != DemoNotificationType.account && recipientUserId != null) ||
        (type == DemoNotificationType.product &&
            destination is! ProductDestination) ||
        (type == DemoNotificationType.account &&
            destination != const SectionDestination(AppSection.profile) &&
            destination != const SectionDestination(AppSection.account)) ||
        destination is InvalidDestination) {
      throw const FormatException('Invalid notification delivery');
    }
  }

  bool isVisibleTo(String? userId) =>
      type != DemoNotificationType.account ||
      (userId != null && recipientUserId == userId);

  @override
  List<Object?> get props => [
    id,
    type,
    title,
    message,
    timestamp,
    destination,
    recipientUserId,
    systemId,
    isRead,
  ];
}

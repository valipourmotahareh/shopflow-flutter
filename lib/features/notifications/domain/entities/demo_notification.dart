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
  });

  final String id;
  final DemoNotificationType type;
  final String title;
  final String message;
  final DateTime timestamp;
  final AppDestination destination;

  @override
  List<Object?> get props => [id, type, title, message, timestamp, destination];
}

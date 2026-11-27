import 'package:equatable/equatable.dart';

/// Only an identifier and ownership hint travel through the OS. Destinations
/// and message content must be resolved from the scoped persisted inbox.
final class NotificationTap extends Equatable {
  const NotificationTap({required this.id, this.ownerId});
  final String id;
  final String? ownerId;

  @override
  List<Object?> get props => [id, ownerId];
}

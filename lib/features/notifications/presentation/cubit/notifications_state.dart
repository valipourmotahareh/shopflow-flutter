import '../../../../core/errors/app_message_code.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/demo_notification.dart';

sealed class NotificationsStatus extends Equatable {
  const NotificationsStatus();
  @override
  List<Object?> get props => const [];
}

final class NotificationsInitial extends NotificationsStatus {
  const NotificationsInitial();
}

final class NotificationsLoading extends NotificationsStatus {
  const NotificationsLoading();
}

final class NotificationsReady extends NotificationsStatus {
  const NotificationsReady();
}

final class NotificationsFailure extends NotificationsStatus {
  const NotificationsFailure(this.code);
  final AppMessageCode code;
  @override
  List<Object?> get props => [code];
}

sealed class NotificationOperationStatus extends Equatable {
  const NotificationOperationStatus();
  @override
  List<Object?> get props => const [];
}

final class NotificationOperationIdle extends NotificationOperationStatus {
  const NotificationOperationIdle();
}

final class NotificationOperationLoading extends NotificationOperationStatus {
  const NotificationOperationLoading();
}

final class NotificationOperationSuccess extends NotificationOperationStatus {
  const NotificationOperationSuccess(this.code);
  final AppMessageCode code;
  @override
  List<Object?> get props => [code];
}

final class NotificationOperationFailure extends NotificationOperationStatus {
  const NotificationOperationFailure(this.code);
  final AppMessageCode code;
  @override
  List<Object?> get props => [code];
}

sealed class NotificationPlatformStatus extends Equatable {
  const NotificationPlatformStatus();
  @override
  List<Object?> get props => const [];
}

final class NotificationPermissionUnknown extends NotificationPlatformStatus {
  const NotificationPermissionUnknown();
}

final class NotificationPermissionGranted extends NotificationPlatformStatus {
  const NotificationPermissionGranted();
}

final class NotificationPermissionDenied extends NotificationPlatformStatus {
  const NotificationPermissionDenied();
}

final class NotificationPlatformUnavailable extends NotificationPlatformStatus {
  const NotificationPlatformUnavailable(this.code);
  final AppMessageCode code;
  @override
  List<Object?> get props => [code];
}

final class NotificationsState extends Equatable {
  NotificationsState({
    List<DemoNotification> items = const [],
    this.userId,
    this.status = const NotificationsInitial(),
    this.operation = const NotificationOperationIdle(),
    this.platform = const NotificationPermissionUnknown(),
  }) : items = List<DemoNotification>.unmodifiable(items);

  final List<DemoNotification> items;
  final String? userId;
  final NotificationsStatus status;
  final NotificationOperationStatus operation;
  final NotificationPlatformStatus platform;
  int get unreadCount => items.where((item) => !item.isRead).length;

  NotificationsState copyWith({
    List<DemoNotification>? items,
    NotificationsStatus? status,
    NotificationOperationStatus? operation,
    NotificationPlatformStatus? platform,
  }) => NotificationsState(
    userId: userId,
    items: items ?? this.items,
    status: status ?? this.status,
    operation: operation ?? this.operation,
    platform: platform ?? this.platform,
  );

  @override
  List<Object?> get props => [userId, items, status, operation, platform];
}

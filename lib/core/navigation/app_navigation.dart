import 'package:flutter/widgets.dart';

import 'app_destination.dart';
import '../../features/notifications/domain/entities/notification_tap.dart';

/// App-owned orchestration, shared by tabs and routes in the same Navigator.
class AppNavigation extends InheritedWidget {
  const AppNavigation({
    super.key,
    required this.open,
    required this.authenticate,
    required this.favorite,
    this.openNotification,
    required super.child,
  });

  final Future<void> Function(AppDestination destination) open;
  final Future<bool> Function() authenticate;
  final Future<void> Function(String productId) favorite;
  final Future<void> Function(NotificationTap tap)? openNotification;

  static AppNavigation of(BuildContext context) {
    final navigation = maybeOf(context);
    if (navigation == null) {
      throw StateError('AppNavigation is missing from the widget tree.');
    }
    return navigation;
  }

  static AppNavigation? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppNavigation>();

  @override
  bool updateShouldNotify(AppNavigation oldWidget) => false;
}

import 'package:flutter/widgets.dart';

import 'app_destination.dart';

/// App-owned orchestration, shared by tabs and routes in the same Navigator.
class AppNavigation extends InheritedWidget {
  const AppNavigation({
    super.key,
    required this.open,
    required this.authenticate,
    required this.favorite,
    required super.child,
  });

  final Future<void> Function(AppDestination destination) open;
  final Future<bool> Function() authenticate;
  final Future<void> Function(String productId) favorite;

  static AppNavigation? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppNavigation>();

  @override
  bool updateShouldNotify(AppNavigation oldWidget) => false;
}

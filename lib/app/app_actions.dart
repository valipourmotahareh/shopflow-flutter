import 'dart:async';

import 'package:flutter/material.dart';

import '../core/errors/app_message_code.dart';
import '../core/localization/localizations_context.dart';
import '../core/localization/localized_message.dart';
import '../core/navigation/app_destination.dart';
import '../features/account/presentation/cubit/auth_cubit.dart';
import '../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../features/favorites/presentation/cubit/favorites_state.dart';
import '../features/notifications/domain/entities/notification_tap.dart';
import '../features/notifications/presentation/cubit/notifications_cubit.dart';

/// Resumes one guest action after login and coalesces requests per product.
final class FavoriteAction {
  FavoriteAction({
    required this.auth,
    required this.favorites,
    required this.authenticate,
    required this.isActive,
  });

  final AuthCubit auth;
  final FavoritesCubit favorites;
  final Future<bool> Function() authenticate;
  final bool Function() isActive;
  final _actions = <String, Future<void>>{};

  Future<void> change(String productId) async {
    final pending = _actions[productId];
    if (pending != null) return pending;
    final action = _change(productId);
    _actions[productId] = action;
    try {
      await action;
    } finally {
      _actions.remove(productId);
    }
  }

  Future<void> _change(String productId) async {
    final guest = auth.state.user == null;
    if (!await authenticate() || !isActive()) return;
    final user = auth.state.user;
    if (user == null) return;
    await favorites.setUser(user.id);
    if (!isActive() || auth.state.user?.id != user.id) return;
    final state = favorites.state;
    final operation = state.operationStatus;
    if (guest) {
      await favorites.add(productId);
    } else if (state.status is FavoritesFailure) {
      await favorites.restore();
    } else if (operation is FavoritesOperationFailure &&
        operation.productId == productId) {
      await favorites.retryOperation(operation.operation, productId);
    } else {
      await favorites.toggle(productId);
    }
  }
}

/// Resolves system taps against the current account and persisted inbox.
final class NotificationAction {
  NotificationAction({
    required this.auth,
    required this.notifications,
    required this.restoration,
    required this.authenticate,
    required this.openDestination,
    required this.navigatorKey,
    required this.isActive,
  });

  final AuthCubit auth;
  final NotificationsCubit notifications;
  final Future<void> restoration;
  final Future<bool> Function() authenticate;
  final Future<void> Function(AppDestination) openDestination;
  final GlobalKey<NavigatorState> navigatorKey;
  final bool Function() isActive;
  final _actions = <String, Future<void>>{};

  void onSystemTap(NotificationTap tap) {
    // Native launch callbacks may precede Navigator and session restoration.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isActive()) unawaited(open(tap));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> open(NotificationTap tap) async {
    final pending = _actions[tap.id];
    if (pending != null) return pending;
    final action = _resolve(tap);
    _actions[tap.id] = action;
    try {
      await action;
    } finally {
      _actions.remove(tap.id);
    }
  }

  Future<void> _resolve(NotificationTap tap) async {
    await restoration;
    if (!isActive()) return;
    if (tap.ownerId != null) {
      if (!await authenticate() || !isActive()) return;
      if (auth.state.user?.id != tap.ownerId) {
        _showMessage(AppMessageCode.notificationWrongOwner);
        return;
      }
    }
    final userId = auth.state.user?.id;
    await notifications.setUser(userId);
    if (!isActive() || auth.state.user?.id != userId) return;
    final notification = await notifications.open(tap);
    if (!isActive() || auth.state.user?.id != userId) return;
    if (notification == null) {
      _showMessage(AppMessageCode.notificationOpenFailed);
      return;
    }
    await openDestination(notification.destination);
  }

  void _showMessage(AppMessageCode code) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizeMessage(context.l10n, code))),
      );
    }
  }
}

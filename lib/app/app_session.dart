import 'dart:async';

import 'package:flutter/material.dart';

import '../features/account/presentation/cubit/auth_cubit.dart';
import '../features/account/presentation/screens/login_screen.dart';
import '../features/cart/presentation/cubit/cart_cubit.dart';
import '../features/catalog/presentation/cubit/catalog_cubit.dart';
import '../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../features/notifications/presentation/cubit/notifications_cubit.dart';
import '../features/notifications/domain/entities/notification_tap.dart';

/// Owns app-scoped initialization and the account-scoped feature bindings.
final class AppSession {
  AppSession({
    required CartCubit cart,
    required CatalogCubit catalog,
    required AuthCubit auth,
    required FavoritesCubit favorites,
    required NotificationsCubit notifications,
  }) : _cart = cart,
       _catalog = catalog,
       _auth = auth,
       _favorites = favorites,
       _notifications = notifications;

  final CartCubit _cart;
  final CatalogCubit _catalog;
  final AuthCubit _auth;
  final FavoritesCubit _favorites;
  final NotificationsCubit _notifications;
  StreamSubscription<String?>? _accountChanges;
  late final Future<void> restoration;

  void start() {
    unawaited(_cart.restore());
    unawaited(_catalog.loadInitial());
    _accountChanges = _auth.stream
        .map((state) => state.user?.id)
        .distinct()
        .listen((id) {
          unawaited(_favorites.setUser(id));
          unawaited(_notifications.setUser(id));
        });
    restoration = _auth.restore();
  }

  void initializeNotifications(void Function(NotificationTap) onTap) {
    unawaited(_notifications.initialize(onTap));
  }

  Future<void> dispose() async {
    await _accountChanges?.cancel();
  }
}

/// Coalesces requests for the same login route and reports cancellation.
final class AppAuthentication {
  AppAuthentication({
    required this.auth,
    required this.restoration,
    required this.navigatorKey,
    required this.isActive,
  });

  final AuthCubit auth;
  final Future<void> restoration;
  final GlobalKey<NavigatorState> navigatorKey;
  final bool Function() isActive;
  Future<bool>? _pendingLogin;

  bool get isLoginPending => _pendingLogin != null;

  void cancelForPublicDestination() {
    if (isLoginPending) {
      navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  Future<bool> authenticate() async {
    await restoration;
    if (!isActive()) return false;
    if (auth.state.user != null) return true;
    final pending = _pendingLogin;
    if (pending != null) return pending;
    final navigator = navigatorKey.currentState;
    if (navigator == null) return false;
    final future = navigator
        .push<bool>(
          MaterialPageRoute<bool>(
            settings: const RouteSettings(name: '/login'),
            builder: (_) => const LoginScreen(returnOnSuccess: true),
          ),
        )
        .then((result) => result == true && auth.state.user != null);
    _pendingLogin = future;
    try {
      return await future;
    } finally {
      _pendingLogin = null;
    }
  }
}

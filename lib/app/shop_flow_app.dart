import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/app_dependencies.dart';
import '../core/navigation/app_navigation.dart';
import '../core/telemetry/analytics.dart';
import '../core/theme/app_theme.dart';
import '../features/account/domain/repositories/auth_repository.dart';
import '../features/cart/domain/repositories/cart_repository.dart';
import '../features/catalog/domain/repositories/product_repository.dart';
import '../features/favorites/domain/repositories/favorites_repository.dart';
import '../features/notifications/domain/repositories/notification_repository.dart';
import '../features/notifications/domain/services/system_notification_gateway.dart';
import 'app_actions.dart';
import 'app_router.dart';
import 'app_session.dart';

class ShopFlowApp extends StatefulWidget {
  const ShopFlowApp({
    super.key,
    this.productRepository,
    this.favoritesRepository,
    this.authRepository,
    this.cartRepository,
    this.favoritesRepositoryForUser,
    this.analytics = const Analytics(),
    this.notificationRepository,
    this.notificationGateway,
  });

  final ProductRepository? productRepository;
  final FavoritesRepository? favoritesRepository;
  final FavoritesRepository Function(String userId)? favoritesRepositoryForUser;
  final AuthRepository? authRepository;
  final CartRepository? cartRepository;
  final Analytics analytics;
  final NotificationRepository? notificationRepository;
  final SystemNotificationGateway? notificationGateway;

  @override
  State<ShopFlowApp> createState() => _ShopFlowAppState();
}

class _ShopFlowAppState extends State<ShopFlowApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AppDependencies _dependencies;
  late final AppSession _session;
  late final AppAuthentication _authentication;
  late final AppRouter _router;
  late final FavoriteAction _favoriteAction;
  late final NotificationAction _notificationAction;

  @override
  void initState() {
    super.initState();
    _dependencies = AppDependencies(
      productRepository: widget.productRepository,
      favoritesRepository: widget.favoritesRepository,
      authRepository: widget.authRepository,
      cartRepository: widget.cartRepository,
      favoritesRepositoryForUser: widget.favoritesRepositoryForUser,
      analytics: widget.analytics,
      notificationRepository: widget.notificationRepository,
      notificationGateway: widget.notificationGateway,
    );
    _session = AppSession(_dependencies)..start();
    bool active() => mounted && _session.isActive;
    _authentication = AppAuthentication(
      auth: _dependencies.auth,
      restoration: _session.restoration,
      navigatorKey: _navigatorKey,
      isActive: active,
    );
    _router = AppRouter(
      dependencies: _dependencies,
      restoration: _session.restoration,
      authentication: _authentication,
      navigatorKey: _navigatorKey,
      isActive: active,
    );
    _favoriteAction = FavoriteAction(
      auth: _dependencies.auth,
      favorites: _dependencies.favorites,
      authenticate: _authentication.authenticate,
      isActive: active,
    );
    _notificationAction = NotificationAction(
      auth: _dependencies.auth,
      notifications: _dependencies.notifications,
      restoration: _session.restoration,
      authenticate: _authentication.authenticate,
      openDestination: _router.open,
      navigatorKey: _navigatorKey,
      isActive: active,
    );
    _session.initializeNotifications(_notificationAction.onSystemTap);
  }

  @override
  void dispose() {
    _router.dispose();
    unawaited(_session.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepositoryProvider<ProductRepository>.value(
        value: _dependencies.products,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _dependencies.auth),
            BlocProvider.value(value: _dependencies.cart),
            BlocProvider.value(value: _dependencies.favorites),
            BlocProvider.value(value: _dependencies.catalog),
            BlocProvider.value(value: _dependencies.notifications),
          ],
          child: MaterialApp(
            navigatorKey: _navigatorKey,
            navigatorObservers: [_router.routeHistory],
            title: 'ShopFlow',
            builder: (context, child) => AppNavigation(
              open: _router.open,
              authenticate: _authentication.authenticate,
              favorite: _favoriteAction.change,
              openNotification: _notificationAction.open,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            theme: buildShopFlowTheme(),
            onGenerateInitialRoutes: _router.initialRoutes,
            onGenerateRoute: _router.generateRoute,
          ),
        ),
      );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/navigation/app_destination.dart';
import '../core/navigation/app_link_parser.dart';
import '../core/navigation/invalid_link_screen.dart';
import '../features/account/presentation/screens/account_screen.dart';
import '../features/cart/presentation/screens/cart_screen.dart';
import '../features/catalog/presentation/cubit/product_details_cubit.dart';
import '../features/catalog/presentation/screens/catalog_screen.dart';
import '../features/catalog/presentation/screens/product_details_screen.dart';
import '../features/favorites/presentation/screens/favorites_screen.dart';
import '../features/notifications/presentation/screens/notifications_screen.dart';
import 'app_session.dart';
import 'app_shell.dart';

/// Owns the single Navigator, tab selection, and incoming destination policy.
final class AppRouter extends WidgetsBindingObserver {
  AppRouter({
    required this.createProductDetailsCubit,
    required this.restoration,
    required this.authentication,
    required this.navigatorKey,
    required this.isActive,
  }) {
    WidgetsBinding.instance.addObserver(this);
  }

  final ProductDetailsCubit Function(String productId)
  createProductDetailsCubit;
  final Future<void> restoration;
  final AppAuthentication authentication;
  final GlobalKey<NavigatorState> navigatorKey;
  final bool Function() isActive;
  final routeHistory = RouteHistory();
  final _selectedTab = ValueNotifier<int>(0);
  int _navigationVersion = 0;

  Future<void> open(AppDestination destination) async {
    final version = ++_navigationVersion;
    await restoration;
    if (!isActive() || version != _navigationVersion) return;
    final requiresLogin =
        destination is SectionDestination &&
        {
          AppSection.favorites,
          AppSection.account,
          AppSection.profile,
          AppSection.login,
        }.contains(destination.section);
    if (!requiresLogin) authentication.cancelForPublicDestination();
    if (requiresLogin && !await authentication.authenticate()) return;
    if (!isActive() || version != _navigationVersion) return;
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    if (destination == const SectionDestination(AppSection.cart) &&
        (routeHistory.currentName?.startsWith('/products/') ?? false)) {
      navigator.push<void>(_route(destination));
    } else if (destination is SectionDestination &&
        destination.section != AppSection.notifications) {
      final index = switch (destination.section) {
        AppSection.catalog => 0,
        AppSection.favorites => 1,
        AppSection.cart => 2,
        _ => 3,
      };
      navigator.popUntil((route) => route.isFirst);
      selectTab(index);
    } else if (routeHistory.currentName != destination.routeName) {
      navigator.push<void>(_route(destination));
    }
  }

  void selectTab(int index) {
    if (isActive()) _selectedTab.value = index;
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    unawaited(open(parseAppLink(routeInformation.uri.toString())));
    return true;
  }

  List<Route<dynamic>> initialRoutes(String initial) {
    final destination = parseAppLink(initial);
    if (destination != const SectionDestination(AppSection.catalog)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (isActive()) unawaited(open(destination));
      });
    }
    return [
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/'),
        builder: (_) => ValueListenableBuilder<int>(
          valueListenable: _selectedTab,
          builder: (_, index, _) => AppShell(
            selectedIndex: index,
            onDestinationSelected: selectTab,
            children: const [
              CatalogScreen(),
              FavoritesScreen(),
              CartScreen(),
              AccountScreen(),
            ],
          ),
        ),
      ),
    ];
  }

  Route<dynamic> generateRoute(RouteSettings settings) =>
      _route(parseAppLink(settings.name ?? ''));

  Route<void> _route(AppDestination destination) => MaterialPageRoute<void>(
    settings: RouteSettings(name: destination.routeName),
    builder: (_) => switch (destination) {
      ProductDestination(:final productId) => BlocProvider(
        create: (_) => createProductDetailsCubit(productId),
        child: ProductDetailsScreen(productId: productId),
      ),
      SectionDestination(section: AppSection.notifications) =>
        const NotificationsScreen(),
      SectionDestination(section: AppSection.catalog) => const CatalogScreen(),
      SectionDestination(section: AppSection.favorites) =>
        const FavoritesScreen(),
      SectionDestination(section: AppSection.cart) => const CartScreen(),
      SectionDestination() => const AccountScreen(),
      InvalidDestination() => const InvalidLinkScreen(),
    },
  );

  void dispose() {
    _navigationVersion++;
    WidgetsBinding.instance.removeObserver(this);
    _selectedTab.dispose();
  }
}

final class RouteHistory extends NavigatorObserver {
  final _routes = <Route<dynamic>>[];
  String? get currentName => _routes.lastOrNull?.settings.name;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute == null) return;
    final index = _routes.indexOf(oldRoute);
    if (index >= 0) {
      _routes.removeAt(index);
      if (newRoute != null) _routes.insert(index, newRoute);
    }
  }
}

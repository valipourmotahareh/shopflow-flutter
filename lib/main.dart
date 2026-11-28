import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/telemetry/analytics.dart';
import 'core/telemetry/error_reporting.dart';
import 'core/telemetry/firebase_telemetry.dart';
import 'core/navigation/app_destination.dart';
import 'core/navigation/app_link_parser.dart';
import 'core/navigation/invalid_link_screen.dart';
import 'features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import 'features/notifications/data/platform/flutter_system_notification_gateway.dart';
import 'features/notifications/domain/entities/notification_tap.dart';
import 'features/notifications/domain/repositories/notification_repository.dart';
import 'features/notifications/domain/services/system_notification_gateway.dart';
import 'features/notifications/presentation/cubit/notifications_cubit.dart';
import 'features/notifications/presentation/screens/notifications_screen.dart';

import 'features/account/data/repositories/shared_preferences_auth_repository.dart';
import 'features/account/domain/repositories/auth_repository.dart';
import 'features/account/presentation/cubit/auth_cubit.dart';
import 'features/account/presentation/screens/account_screen.dart';
import 'features/account/presentation/widgets/auth_app_shell.dart';

import 'features/cart/data/repositories/shared_preferences_cart_repository.dart';
import 'features/cart/domain/repositories/cart_repository.dart';
import 'features/cart/presentation/cubit/cart_cubit.dart';
import 'features/cart/presentation/screens/cart_screen.dart';
import 'core/navigation/app_navigation.dart';
import 'features/account/domain/demo_account.dart';
import 'features/account/presentation/screens/login_screen.dart';
import 'features/catalog/data/repositories/mock_product_repository.dart';
import 'features/catalog/data/sources/mock_product_details_source.dart';
import 'features/catalog/domain/repositories/product_repository.dart';
import 'features/catalog/presentation/cubit/catalog_cubit.dart';
import 'features/catalog/presentation/cubit/product_details_cubit.dart';
import 'features/catalog/presentation/screens/catalog_screen.dart';
import 'features/catalog/presentation/screens/product_details_screen.dart';
import 'features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'features/favorites/domain/repositories/favorites_repository.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/favorites/presentation/cubit/favorites_state.dart';
import 'features/favorites/presentation/screens/favorites_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final telemetry = await initializeTelemetry();
  if (telemetry.crashReportingAvailable) {
    installErrorReporting(telemetry.errorReporter);
  }
  runApp(MyApp(analytics: telemetry.analytics));
}

class MyApp extends StatefulWidget {
  const MyApp({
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
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _routes = _RouteHistory();
  final _notificationActions = <String, Future<void>>{};
  final _favoriteActions = <String, Future<void>>{};
  late final ProductRepository _products;
  late final AuthCubit _auth;
  late final FavoritesCubit _favorites;
  late final CartCubit _cart;
  late final CatalogCubit _catalog;
  late final NotificationsCubit _notifications;
  late final Future<void> _restoration;
  late final StreamSubscription<String?> _sessionSubscription;
  Future<bool>? _loginFuture;
  final _selectedTab = ValueNotifier<int>(0);
  int _navigationVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _products = widget.productRepository ?? MockProductRepository();
    _auth = AuthCubit(
      repository: widget.authRepository ?? SharedPreferencesAuthRepository(),
      analytics: widget.analytics,
    );
    FavoritesRepository repositoryForUser(String id) =>
        widget.favoritesRepositoryForUser?.call(id) ??
        (id == demoUser.id ? widget.favoritesRepository : null) ??
        SharedPreferencesFavoritesRepository(
          productRepository: _products,
          userId: id,
        );
    _favorites = FavoritesCubit(
      repositoryForUser: repositoryForUser,
      productRepository: _products,
      analytics: widget.analytics,
    );
    _cart = CartCubit(
      cartRepository:
          widget.cartRepository ??
          SharedPreferencesCartRepository(productRepository: _products),
      productRepository: _products,
      analytics: widget.analytics,
    )..restore();
    _catalog = CatalogCubit(repository: _products, analytics: widget.analytics)
      ..loadInitial();
    _notifications = NotificationsCubit(
      repository:
          widget.notificationRepository ??
          SharedPreferencesNotificationRepository(),
      platform:
          widget.notificationGateway ?? FlutterSystemNotificationGateway(),
      analytics: widget.analytics,
    );
    unawaited(_notifications.initialize(_systemNotificationTapped));
    _sessionSubscription = _auth.stream
        .map((state) => state.user?.id)
        .distinct()
        .listen((id) {
          unawaited(_favorites.setUser(id));
          unawaited(_notifications.setUser(id));
        });
    _restoration = _auth.restore();
  }

  void _systemNotificationTapped(NotificationTap tap) {
    // The native launch callback can arrive before Navigator/session restore.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_openNotification(tap));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _openNotification(NotificationTap tap) async {
    final pending = _notificationActions[tap.id];
    if (pending != null) return pending;
    final action = _resolveNotification(tap);
    _notificationActions[tap.id] = action;
    try {
      await action;
    } finally {
      _notificationActions.remove(tap.id);
    }
  }

  Future<void> _resolveNotification(NotificationTap tap) async {
    await _restoration;
    if (!mounted) return;
    if (tap.ownerId != null) {
      if (!await _authenticate() || !mounted) return;
      if (_auth.state.user?.id != tap.ownerId) {
        _notificationMessage('این اعلان در حساب فعلی در دسترس نیست.');
        return;
      }
    }
    await _notifications.setUser(_auth.state.user?.id);
    final notification = await _notifications.open(tap);
    if (!mounted) return;
    if (notification == null) {
      _notificationMessage('اعلان در دسترس نیست یا ثبت خواندن آن انجام نشد.');
      return;
    }
    await _open(notification.destination);
  }

  void _notificationMessage(String message) {
    final context = _navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<bool> _authenticate() async {
    await _restoration;
    if (!mounted) return false;
    if (_auth.state.user != null) return true;
    final pending = _loginFuture;
    if (pending != null) return pending;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return false;
    final future = navigator
        .push<bool>(
          MaterialPageRoute<bool>(
            settings: const RouteSettings(name: '/login'),
            builder: (_) => const LoginScreen(returnOnSuccess: true),
          ),
        )
        .then((result) => result == true && _auth.state.user != null);
    _loginFuture = future;
    try {
      return await future;
    } finally {
      _loginFuture = null;
    }
  }

  Future<void> _favorite(String id) async {
    final pending = _favoriteActions[id];
    if (pending != null) return pending;
    final action = _changeFavorite(id);
    _favoriteActions[id] = action;
    try {
      await action;
    } finally {
      _favoriteActions.remove(id);
    }
  }

  Future<void> _changeFavorite(String id) async {
    final guest = _auth.state.user == null;
    if (!await _authenticate() || !mounted) return;
    final user = _auth.state.user;
    if (user == null) return;
    await _favorites.setUser(user.id);
    if (!mounted || _auth.state.user?.id != user.id) return;
    final state = _favorites.state;
    final operation = state.operationStatus;
    if (guest) {
      await _favorites.add(id);
    } else if (state.status is FavoritesFailure) {
      await _favorites.restore();
    } else if (operation is FavoritesOperationFailure &&
        operation.productId == id) {
      await _favorites.retryOperation(operation.operation, id);
    } else {
      await _favorites.toggle(id);
    }
  }

  void _selectTab(int index) {
    if (!mounted) return;
    _selectedTab.value = index;
  }

  Future<void> _open(AppDestination destination) async {
    final version = ++_navigationVersion;
    await _restoration;
    final protected =
        destination is SectionDestination &&
        {
          AppSection.favorites,
          AppSection.account,
          AppSection.profile,
          AppSection.login,
        }.contains(destination.section);
    if (!protected && _loginFuture != null) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    if (protected && !await _authenticate()) return;
    if (!mounted || version != _navigationVersion) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    if (destination == const SectionDestination(AppSection.cart) &&
        (_routes.currentName?.startsWith('/products/') ?? false)) {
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
      _selectTab(index);
    } else if (_routes.currentName != destination.routeName) {
      navigator.push<void>(_route(destination));
    }
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation information) async {
    unawaited(_open(parseAppLink(information.uri.toString())));
    return true;
  }

  Route<void> _route(AppDestination destination) => MaterialPageRoute<void>(
    settings: RouteSettings(name: destination.routeName),
    builder: (_) => switch (destination) {
      ProductDestination(:final productId) => BlocProvider(
        create: (_) => ProductDetailsCubit(
          analytics: widget.analytics,
          loadDetails: MockProductDetailsSource(
            productRepository: _products,
          ).getDetails,
        )..load(productId),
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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _selectedTab.dispose();
    unawaited(_sessionSubscription.cancel());
    unawaited(_catalog.close());
    unawaited(_notifications.close());
    unawaited(_favorites.close());
    unawaited(_cart.close());
    unawaited(_auth.close());
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => RepositoryProvider<ProductRepository>.value(
    value: _products,
    child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _auth),
        BlocProvider.value(value: _cart),
        BlocProvider.value(value: _favorites),
        BlocProvider.value(value: _catalog),
        BlocProvider.value(value: _notifications),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        navigatorObservers: [_routes],
        title: 'ShopFlow',
        builder: (context, child) => AppNavigation(
          open: _open,
          authenticate: _authenticate,
          favorite: _favorite,
          openNotification: _openNotification,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
          scaffoldBackgroundColor: const Color(0xFFFAF9FC),
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            backgroundColor: Color(0xFFFAF9FC),
            scrolledUnderElevation: 0,
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFE8E4ED)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        onGenerateInitialRoutes: (initial) {
          final destination = parseAppLink(initial);
          if (destination != const SectionDestination(AppSection.catalog)) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => unawaited(_open(destination)),
            );
          }
          return [
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/'),
              builder: (_) => ValueListenableBuilder<int>(
                valueListenable: _selectedTab,
                builder: (_, index, _) => AuthAppShell(
                  selectedIndex: index,
                  onDestinationSelected: _selectTab,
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
        },
        onGenerateRoute: (settings) =>
            _route(parseAppLink(settings.name ?? '')),
      ),
    ),
  );
}

class _RouteHistory extends NavigatorObserver {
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
}

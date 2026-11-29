import 'package:get_it/get_it.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_actions.dart';
import '../../app/app_router.dart';
import '../../app/app_session.dart';

import '../telemetry/analytics.dart';
import '../../features/account/data/repositories/shared_preferences_auth_repository.dart';
import '../../features/account/domain/demo_account.dart';
import '../../features/account/domain/repositories/auth_repository.dart';
import '../../features/account/presentation/cubit/auth_cubit.dart';
import '../../features/cart/data/repositories/shared_preferences_cart_repository.dart';
import '../../features/cart/domain/repositories/cart_repository.dart';
import '../../features/cart/presentation/cubit/cart_cubit.dart';
import '../../features/catalog/data/repositories/mock_product_repository.dart';
import '../../features/catalog/data/sources/mock_product_details_source.dart';
import '../../features/catalog/domain/repositories/product_repository.dart';
import '../../features/catalog/presentation/cubit/catalog_cubit.dart';
import '../../features/catalog/presentation/cubit/product_details_cubit.dart';
import '../../features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import '../../features/favorites/domain/repositories/favorites_repository.dart';
import '../../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../../features/notifications/data/platform/flutter_system_notification_gateway.dart';
import '../../features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import '../../features/notifications/domain/repositories/notification_repository.dart';
import '../../features/notifications/domain/services/system_notification_gateway.dart';
import '../../features/notifications/presentation/cubit/notifications_cubit.dart';

/// Owns dependency registrations and app-scoped resource disposal.
final class AppCompositionRoot {
  AppCompositionRoot({
    ProductRepository? productRepository,
    FavoritesRepository? favoritesRepository,
    FavoritesRepository Function(String userId)? favoritesRepositoryForUser,
    AuthRepository? authRepository,
    CartRepository? cartRepository,
    Analytics analytics = const Analytics(),
    NotificationRepository? notificationRepository,
    SystemNotificationGateway? notificationGateway,
    Locale locale = const Locale('fa'),
  }) : _container = GetIt.asNewInstance() {
    _container.registerSingleton<Analytics>(analytics);
    _registerRepositories(
      productRepository: productRepository,
      authRepository: authRepository,
      cartRepository: cartRepository,
      notificationRepository: notificationRepository,
      notificationGateway: notificationGateway,
      locale: locale,
    );
    _registerCubits(
      favoritesRepository: favoritesRepository,
      favoritesRepositoryForUser: favoritesRepositoryForUser,
    );
    _registerAppServices();
  }

  final GetIt _container;
  final navigatorKey = GlobalKey<NavigatorState>();
  bool Function() _isMounted = () => false;
  bool _started = false;
  bool _disposed = false;

  bool _isActive() => !_disposed && _isMounted();

  void _registerRepositories({
    required ProductRepository? productRepository,
    required AuthRepository? authRepository,
    required CartRepository? cartRepository,
    required NotificationRepository? notificationRepository,
    required SystemNotificationGateway? notificationGateway,
    required Locale locale,
  }) {
    _container.registerSingleton<ProductRepository>(
      productRepository ?? MockProductRepository(),
    );
    _container.registerSingleton<AuthRepository>(
      authRepository ?? SharedPreferencesAuthRepository(),
    );
    _container.registerSingleton<NotificationRepository>(
      notificationRepository ?? SharedPreferencesNotificationRepository(),
    );
    _container.registerSingleton<SystemNotificationGateway>(
      notificationGateway ?? FlutterSystemNotificationGateway(locale: locale),
    );
    _container.registerLazySingleton<CartRepository>(
      () =>
          cartRepository ??
          SharedPreferencesCartRepository(productRepository: products),
    );
  }

  void _registerCubits({
    required FavoritesRepository? favoritesRepository,
    required FavoritesRepository Function(String userId)?
    favoritesRepositoryForUser,
  }) {
    final analytics = _container<Analytics>();
    _container.registerLazySingleton<AuthCubit>(
      () => AuthCubit(
        repository: _container<AuthRepository>(),
        analytics: analytics,
      ),
      dispose: (cubit) => cubit.close(),
    );
    _container.registerLazySingleton<FavoritesCubit>(
      () => FavoritesCubit(
        repositoryForUser: (userId) => _resolveFavoritesRepository(
          userId,
          favoritesRepository: favoritesRepository,
          favoritesRepositoryForUser: favoritesRepositoryForUser,
        ),
        productRepository: products,
        analytics: analytics,
      ),
      dispose: (cubit) => cubit.close(),
    );
    _container.registerLazySingleton<CartCubit>(
      () => CartCubit(
        cartRepository: _container<CartRepository>(),
        productRepository: products,
        analytics: analytics,
      ),
      dispose: (cubit) => cubit.close(),
    );
    _container.registerLazySingleton<CatalogCubit>(
      () => CatalogCubit(repository: products, analytics: analytics),
      dispose: (cubit) => cubit.close(),
    );
    _container.registerLazySingleton<NotificationsCubit>(
      () => NotificationsCubit(
        repository: _container<NotificationRepository>(),
        platform: _container<SystemNotificationGateway>(),
        analytics: analytics,
      ),
      dispose: (cubit) => cubit.close(),
    );
    _container.registerFactoryParam<ProductDetailsCubit, String, void>(
      (productId, _) => ProductDetailsCubit(
        analytics: analytics,
        loadDetails: MockProductDetailsSource(
          productRepository: products,
        ).getDetails,
      )..load(productId),
    );
  }

  void _registerAppServices() {
    _container.registerLazySingleton<AppSession>(
      () => AppSession(
        cart: cart,
        catalog: catalog,
        auth: auth,
        favorites: favorites,
        notifications: notifications,
      ),
    );
    _container.registerLazySingleton<AppAuthentication>(
      () => AppAuthentication(
        auth: auth,
        restoration: _container<AppSession>().restoration,
        navigatorKey: navigatorKey,
        isActive: _isActive,
      ),
    );
    _container.registerLazySingleton<AppRouter>(
      () => AppRouter(
        createProductDetailsCubit: createProductDetailsCubit,
        restoration: _container<AppSession>().restoration,
        authentication: authentication,
        navigatorKey: navigatorKey,
        isActive: _isActive,
      ),
    );
    _container.registerLazySingleton<FavoriteAction>(
      () => FavoriteAction(
        auth: auth,
        favorites: favorites,
        authenticate: authentication.authenticate,
        isActive: _isActive,
      ),
    );
    _container.registerLazySingleton<NotificationAction>(
      () => NotificationAction(
        auth: auth,
        notifications: notifications,
        restoration: _container<AppSession>().restoration,
        authenticate: authentication.authenticate,
        openDestination: router.open,
        navigatorKey: navigatorKey,
        isActive: _isActive,
      ),
    );
  }

  void start({required bool Function() isMounted}) {
    if (_started || _disposed) {
      throw StateError('App composition can only be started once.');
    }
    _started = true;
    _isMounted = isMounted;
    final session = _container<AppSession>()..start();
    session.initializeNotifications(notificationAction.onSystemTap);
  }

  FavoritesRepository _resolveFavoritesRepository(
    String userId, {
    required FavoritesRepository? favoritesRepository,
    required FavoritesRepository Function(String userId)?
    favoritesRepositoryForUser,
  }) =>
      favoritesRepositoryForUser?.call(userId) ??
      (userId == demoUser.id ? favoritesRepository : null) ??
      SharedPreferencesFavoritesRepository(
        productRepository: products,
        userId: userId,
      );

  ProductRepository get products => _container<ProductRepository>();
  AuthCubit get auth => _container<AuthCubit>();
  FavoritesCubit get favorites => _container<FavoritesCubit>();
  CartCubit get cart => _container<CartCubit>();
  CatalogCubit get catalog => _container<CatalogCubit>();
  NotificationsCubit get notifications => _container<NotificationsCubit>();

  ProductDetailsCubit createProductDetailsCubit(String productId) =>
      _container<ProductDetailsCubit>(param1: productId);

  AppAuthentication get authentication => _container<AppAuthentication>();
  AppRouter get router => _container<AppRouter>();
  FavoriteAction get favoriteAction => _container<FavoriteAction>();
  NotificationAction get notificationAction => _container<NotificationAction>();

  Future<void> dispose() async {
    _disposed = true;
    if (_started) router.dispose();
    final cancellation = _started ? _container<AppSession>().dispose() : null;
    final disposal = _container.reset(dispose: true);
    if (cancellation != null) await cancellation;
    await disposal;
  }
}

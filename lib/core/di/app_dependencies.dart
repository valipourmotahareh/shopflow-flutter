import 'package:get_it/get_it.dart';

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

/// Per-app composition root. Features receive dependencies through constructors;
/// only this boundary resolves registrations from GetIt.
final class AppDependencies {
  AppDependencies({
    ProductRepository? productRepository,
    FavoritesRepository? favoritesRepository,
    FavoritesRepository Function(String userId)? favoritesRepositoryForUser,
    AuthRepository? authRepository,
    CartRepository? cartRepository,
    Analytics analytics = const Analytics(),
    NotificationRepository? notificationRepository,
    SystemNotificationGateway? notificationGateway,
  }) : _container = GetIt.asNewInstance() {
    final container = _container;
    container.registerSingleton<Analytics>(analytics);
    container.registerSingleton<ProductRepository>(
      productRepository ?? MockProductRepository(),
    );
    container.registerSingleton<AuthRepository>(
      authRepository ?? SharedPreferencesAuthRepository(),
    );
    container.registerSingleton<NotificationRepository>(
      notificationRepository ?? SharedPreferencesNotificationRepository(),
    );
    container.registerSingleton<SystemNotificationGateway>(
      notificationGateway ?? FlutterSystemNotificationGateway(),
    );
    container.registerLazySingleton<CartRepository>(
      () =>
          cartRepository ??
          SharedPreferencesCartRepository(
            productRepository: container<ProductRepository>(),
          ),
    );
    container.registerLazySingleton<AuthCubit>(
      () => AuthCubit(
        repository: container<AuthRepository>(),
        analytics: container<Analytics>(),
      ),
      dispose: (cubit) => cubit.close(),
    );
    container.registerLazySingleton<FavoritesCubit>(
      () => FavoritesCubit(
        repositoryForUser: (userId) =>
            favoritesRepositoryForUser?.call(userId) ??
            (userId == demoUser.id ? favoritesRepository : null) ??
            SharedPreferencesFavoritesRepository(
              productRepository: container<ProductRepository>(),
              userId: userId,
            ),
        productRepository: container<ProductRepository>(),
        analytics: container<Analytics>(),
      ),
      dispose: (cubit) => cubit.close(),
    );
    container.registerLazySingleton<CartCubit>(
      () => CartCubit(
        cartRepository: container<CartRepository>(),
        productRepository: container<ProductRepository>(),
        analytics: container<Analytics>(),
      ),
      dispose: (cubit) => cubit.close(),
    );
    container.registerLazySingleton<CatalogCubit>(
      () => CatalogCubit(
        repository: container<ProductRepository>(),
        analytics: container<Analytics>(),
      ),
      dispose: (cubit) => cubit.close(),
    );
    container.registerLazySingleton<NotificationsCubit>(
      () => NotificationsCubit(
        repository: container<NotificationRepository>(),
        platform: container<SystemNotificationGateway>(),
        analytics: container<Analytics>(),
      ),
      dispose: (cubit) => cubit.close(),
    );
    container.registerFactoryParam<ProductDetailsCubit, String, void>(
      (productId, _) => ProductDetailsCubit(
        analytics: container<Analytics>(),
        loadDetails: MockProductDetailsSource(
          productRepository: container<ProductRepository>(),
        ).getDetails,
      )..load(productId),
    );
  }

  final GetIt _container;

  ProductRepository get products => _container<ProductRepository>();
  AuthCubit get auth => _container<AuthCubit>();
  FavoritesCubit get favorites => _container<FavoritesCubit>();
  CartCubit get cart => _container<CartCubit>();
  CatalogCubit get catalog => _container<CatalogCubit>();
  NotificationsCubit get notifications => _container<NotificationsCubit>();

  ProductDetailsCubit createProductDetailsCubit(String productId) =>
      _container<ProductDetailsCubit>(param1: productId);

  Future<void> dispose() => _container.reset(dispose: true);
}

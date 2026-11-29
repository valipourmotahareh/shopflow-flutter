import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';
import 'package:shopflow/features/account/presentation/cubit/auth_cubit.dart';
import 'package:shopflow/features/account/presentation/screens/login_screen.dart';
import 'package:shopflow/features/account/presentation/screens/profile_screen.dart';
import 'package:shopflow/features/cart/data/repositories/shared_preferences_cart_repository.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/data/sources/product_image_pool.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_card.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:shopflow/core/di/app_composition_root.dart';
import 'package:shopflow/main.dart';
import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/features/notifications/data/sources/demo_notifications.dart';
import 'package:shopflow/features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import 'features/notifications/notification_test_fixtures.dart';

import 'core/telemetry/telemetry_test_fixtures.dart'
    show MemoryAuth, RecordingAnalytics;
import 'features/account/auth_test_fixtures.dart' show MemoryPreferences;

Future<void> signIn(WidgetTester tester) async {
  await tester.tap(find.text('استفاده از حساب نمایشی'));
  await tester.pump();
  await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
  await tester.tap(find.byKey(const ValueKey('login-submit')));
  await tester.pumpAndSettle();
}

Future<void> link(WidgetTester tester, String location) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    SystemChannels.navigation.codec.encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': location}),
    ),
    null,
  );
  await tester.pumpAndSettle();
}

class HeldPagination implements ProductRepository {
  HeldPagination(this.delegate);
  final ProductRepository delegate;
  final nextPage = Completer<ProductPage>();
  int pageTwoRequests = 0;
  @override
  Future<Product?> getProductById(String id) => delegate.getProductById(id);
  @override
  Future<ProductPage> getProducts(ProductQuery query) {
    if (query.page == 2) {
      pageTwoRequests++;
      return nextPage.future;
    }
    return delegate.getProducts(query);
  }
}

void main() {
  late MemoryAuth auth;
  late MemoryPreferences preferences;
  late ProductRepository products;
  late RecordingAnalytics analytics;
  setUp(() {
    auth = MemoryAuth();
    analytics = RecordingAnalytics();
    preferences = MemoryPreferences();
    products = MockProductRepository(
      products: List.generate(
        50,
        (index) => Product(
          id: 'item-$index',
          name: 'محصول آزمون $index',
          price: (index + 1) * 100000,
          categoryId: index.isEven ? 'skincare' : 'haircare',
          stock: 5,
          thumbnailPath: productThumbnailPath('item-$index', 'skincare'),
          createdAt: DateTime.utc(2026).subtract(Duration(days: index)),
        ),
      ),
    );
  });
  Widget app() => ShopFlowApp(
    createCompositionRoot: (locale) => AppCompositionRoot(
      locale: locale,
      notificationRepository: SharedPreferencesNotificationRepository(
        preferences: preferences,
      ),
      notificationGateway: FakeSystemNotifications(),
      analytics: Analytics(analytics),
      productRepository: products,
      authRepository: auth,
      favoritesRepositoryForUser: (id) => SharedPreferencesFavoritesRepository(
        userId: id,
        preferences: preferences,
        productRepository: products,
      ),
      cartRepository: SharedPreferencesCartRepository(
        preferences: preferences,
        productRepository: products,
      ),
    ),
  );

  testWidgets(
    'guest startup, cancelled and failed login never change favorites; success resumes once',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      final context = tester.element(find.byType(CatalogScreen));
      final favorites = context.read<FavoritesCubit>();
      final heart = find.byKey(const ValueKey('favorite-item-0'));
      final request = tester.widget<IconButton>(heart).onPressed;
      request?.call();
      request?.call();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(favorites.state.favorites.products, isEmpty);
      expect(
        preferences.values.keys.where((k) => k.contains('favorites')),
        isEmpty,
      );
      await tester.tap(heart);
      await tester.pumpAndSettle();
      auth.fail = true;
      await signIn(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(favorites.state.favorites.products, isEmpty);
      auth.fail = false;
      await signIn(tester);
      expect(find.byType(LoginScreen), findsNothing);
      expect(favorites.state.favorites.products.keys, ['item-0']);
      expect(
        preferences
            .values[SharedPreferencesFavoritesRepository.storageKeyForUser(
          demoUser.id,
        )],
        ['item-0'],
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(favorites.state.favorites.products.keys, ['item-0']);
      expect(find.byType(Navigator), findsOneWidget);
      expect(
        analytics.events.where((event) => event.name == 'favorite_add'),
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'details favorite returns to the same product and protected links resume or cancel safely',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await link(tester, 'shopflow://products/item-0');
      await tester.tap(find.byKey(const ValueKey('favorite-item-0')));
      await tester.pumpAndSettle();
      await signIn(tester);
      expect(
        tester
            .widget<ProductDetailsScreen>(find.byType(ProductDetailsScreen))
            .productId,
        'item-0',
      );
      await tester
          .element(find.byType(ProductDetailsScreen))
          .read<AuthCubit>()
          .logout();
      await tester.pumpAndSettle();
      await link(tester, 'shopflow://favorites');
      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailsScreen), findsOneWidget);
      await link(tester, 'shopflow://profile');
      await signIn(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'guest cart survives login logout and restart, while active favorites are cleared',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(CatalogScreen));
      final cart = context.read<CartCubit>();
      await cart.addProduct('item-0');
      await cart.incrementQuantity('item-0');
      await tester.tap(find.byKey(const ValueKey('favorite-item-0')));
      await tester.pumpAndSettle();
      await signIn(tester);
      final favorites = context.read<FavoritesCubit>();
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('logout-submit')));
      await tester.pumpAndSettle();
      expect(favorites.state.favorites.products, isEmpty);
      expect(
        preferences
            .values[SharedPreferencesFavoritesRepository.storageKeyForUser(
          demoUser.id,
        )],
        ['item-0'],
      );
      expect(cart.state.totalItemCount, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final restored = tester.element(find.byType(CatalogScreen));
      expect(restored.read<CartCubit>().state.cart.quantities['item-0'], 2);
      expect(restored.read<FavoritesCubit>().state.favorites.products, isEmpty);
      expect(restored.read<AuthCubit>().state.user, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tabs preserve catalog query, scroll position and shared Cubits',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(CatalogScreen));
      final cubit = context.read<CatalogCubit>();
      await cubit.updateQuery(const ProductQuery(categoryId: 'skincare'));
      await tester.pumpAndSettle();
      expect(cubit.state.totalCount, 25);
      final scrollable = find
          .descendant(
            of: find.byType(CatalogScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final scrollState = tester.state<ScrollableState>(scrollable);
      scrollState.position.jumpTo(240);
      await tester.pump();
      final offset = scrollState.position.pixels;
      await tester.tap(find.byKey(const ValueKey('tab-cart')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-catalog')));
      await tester.pumpAndSettle();
      expect(
        tester.element(find.byType(CatalogScreen)).read<CatalogCubit>(),
        same(cubit),
      );
      expect(cubit.state.query.categoryId, 'skincare');
      expect(scrollState.position.pixels, offset);
      expect(find.byType(Navigator), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'unrelated cart and favorite operations do not rebuild other product controls',
    (tester) async {
      auth.user = demoUser;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(CatalogScreen));
      final heartFinder = find.byKey(const ValueKey('favorite-item-0'));
      final cartFinder = find.byKey(const ValueKey('cart-add-item-0'));
      final heart = tester.widget<IconButton>(heartFinder);
      final cartButton = tester.widget<FilledButton>(cartFinder);
      await context.read<FavoritesCubit>().add('item-1');
      await context.read<CartCubit>().addProduct('item-1');
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(heartFinder), same(heart));
      expect(tester.widget<FilledButton>(cartFinder), same(cartButton));
      await context.read<FavoritesCubit>().add('item-0');
      await context.read<CartCubit>().addProduct('item-0');
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(heartFinder), isNot(same(heart)));
      expect(tester.widget<IconButton>(heartFinder).isSelected, isTrue);
      expect(tester.widget<FilledButton>(cartFinder), isNot(same(cartButton)));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'account notifications are owner-scoped and disappear on logout',
    (tester) async {
      expect(demoNotifications.where((n) => n.isVisibleTo(null)), hasLength(2));
      expect(
        demoNotifications.where((n) => n.isVisibleTo('other-user')),
        hasLength(2),
      );
      auth.user = demoUser;
      await seedNotificationHistory(preferences);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await link(tester, 'shopflow://notifications');
      expect(find.byKey(const ValueKey('demo-account-001')), findsOneWidget);
      await tester
          .element(find.byKey(const ValueKey('demo-account-001')))
          .read<AuthCubit>()
          .logout();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('demo-account-001')), findsNothing);
      expect(find.byKey(const ValueKey('demo-product-001')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final (width, scale) in [
    (320.0, 1.0),
    (360.0, 1.15),
    (360.0, 1.3),
    (414.0, 1.5),
    (414.0, 2.0),
    (720.0, 2.0),
  ]) {
    testWidgets('catalog cards fit long text at $width / $scale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      products = MockProductRepository(
        products: List.generate(
          50,
          (index) => Product(
            id: 'long-$index',
            name: 'سرم آبرسان پوست هیالورونیک اسید تراست ۲۰ میل $index',
            price: 9790000,
            categoryId: 'skincare',
            stock: 5,
            thumbnailPath: productThumbnailPath('long-$index', 'skincare'),
            createdAt: DateTime.utc(2026).subtract(Duration(days: index)),
          ),
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final scroll = find.byKey(const PageStorageKey('catalog-scroll'));
      for (var index = 0; index < 5; index++) {
        await tester.drag(scroll, const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.byType(ProductCard), findsWidgets);
    });
  }
  for (final width in [320.0, 360.0, 414.0]) {
    testWidgets(
      'RTL shell and login remain usable at width $width with large text and keyboard',
      (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        auth.user = demoUser;
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.byType(CatalogScreen))),
          TextDirection.rtl,
        );
        for (final key in [
          'tab-favorites',
          'tab-cart',
          'account-access',
          'tab-catalog',
        ]) {
          await tester.tap(find.byKey(ValueKey(key)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.tap(find.byKey(const ValueKey('account-access')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('logout-submit')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('logout-submit')));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        addTearDown(tester.view.resetViewInsets);
        await tester.pump();
        await tester.ensureVisible(find.byKey(const ValueKey('login-email')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('login-email')));
        await tester.pump();
        await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('login-submit')));
        await tester.pumpAndSettle();
        expect(find.text('ایمیل را وارد کنید.'), findsOneWidget);
        expect(find.text('رمز عبور را وارد کنید.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'typing before debounce and pagination status do not rebuild the grid; duplicate pagination is rejected',
    (tester) async {
      final delegate = products;
      final controlled = HeldPagination(delegate);
      products = controlled;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final cubit = tester
          .element(find.byType(CatalogScreen))
          .read<CatalogCubit>();
      final card = tester.widget<ProductCard>(find.byType(ProductCard).first);
      await tester.enterText(
        find.byKey(const ValueKey('catalog-search')),
        'محصول',
      );
      await tester.pump(const Duration(milliseconds: 349));
      expect(cubit.state.query.search, isNull);
      expect(
        tester.widget<ProductCard>(find.byType(ProductCard).first),
        same(card),
      );
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(cubit.state.query.search, 'محصول');
      final beforePagination = tester.widget<ProductCard>(
        find.byType(ProductCard).first,
      );
      final first = cubit.loadMore();
      final duplicate = cubit.loadMore();
      await tester.pump();
      expect(controlled.pageTwoRequests, 1);
      expect(
        tester.widget<ProductCard>(find.byType(ProductCard).first),
        same(beforePagination),
      );
      controlled.nextPage.complete(
        await delegate.getProducts(cubit.state.query.copyWith(page: 2)),
      );
      await first;
      await duplicate;
      await tester.pumpAndSettle();
      expect(cubit.state.totalCount, 50);
      expect(cubit.state.products, hasLength(40));
      expect(cubit.state.products.map((p) => p.id).toSet(), hasLength(40));
      expect(tester.takeException(), isNull);
    },
  );
}

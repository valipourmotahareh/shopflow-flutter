import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';
import 'package:shopflow/features/account/presentation/cubit/auth_cubit.dart';
import 'package:shopflow/features/account/presentation/cubit/auth_state.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_state.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/data/sources/mock_product_details_source.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_details.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_state.dart';
import 'package:shopflow/features/catalog/presentation/cubit/product_details_cubit.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';

import 'telemetry_test_fixtures.dart';

final class ControlledProducts implements ProductRepository {
  final requests = <({ProductQuery query, Completer<ProductPage> result})>[];
  @override
  Future<ProductPage> getProducts(ProductQuery query) {
    final result = Completer<ProductPage>();
    requests.add((query: query, result: result));
    return result.future;
  }

  @override
  Future<Product?> getProductById(String id) async => null;
}

void main() {
  late RecordingAnalytics service;
  late Analytics analytics;
  late MockProductRepository products;
  setUp(() {
    service = RecordingAnalytics();
    analytics = Analytics(service);
    products = MockProductRepository(
      products: [
        Product(
          id: 'cream',
          name: 'Cream',
          price: 100000,
          categoryId: 'skin',
          stock: 3,
          thumbnailPath: 'missing.webp',
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
  });

  test(
    'details logs only accepted successful view, never missing/stale/closed responses',
    () async {
      final details = await MockProductDetailsSource(
        productRepository: products,
      ).getDetails('cream');
      final requests = <Completer<ProductDetails?>>[];
      final cubit = ProductDetailsCubit(
        analytics: analytics,
        loadDetails: (_) {
          final request = Completer<ProductDetails?>();
          requests.add(request);
          return request.future;
        },
      );
      final stale = cubit.load('old');
      final current = cubit.load('cream');
      expect(service.events, isEmpty);
      requests[0].complete(details);
      await stale;
      expect(service.events, isEmpty);
      requests[1].complete(details);
      await current;
      expect(service.recorded.single, {
        'name': 'product_view',
        'parameters': {'product_id': 'cream'},
      });
      final repeat = cubit.load('cream');
      requests[2].complete(details);
      await repeat;
      final missing = cubit.load('missing');
      requests[3].complete(null);
      await missing;
      final failed = cubit.load('error');
      requests[4].completeError(StateError('lookup failed'));
      await failed;
      final closing = cubit.load('late');
      await cubit.close();
      requests[5].complete(details);
      await closing;
      expect(service.events.length, 1);
    },
  );

  test(
    'search logs accepted page one only without raw query text or PII',
    () async {
      final repository = ControlledProducts();
      final cubit = CatalogCubit(repository: repository, analytics: analytics);
      addTearDown(cubit.close);
      final initial = cubit.loadInitial();
      repository.requests[0].result.complete(
        ProductPage(items: [], hasMore: false),
      );
      await initial;
      final old = cubit.updateQuery(const ProductQuery(search: 'old'));
      final current = cubit.updateQuery(
        const ProductQuery(search: 'private@example.com'),
      );
      repository.requests[1].result.complete(
        ProductPage(items: [], hasMore: false),
      );
      await old;
      expect(service.events, isEmpty);
      repository.requests[2].result.complete(
        ProductPage(
          items: [
            await products.getProductById('cream') ??
                (throw StateError('fixture')),
          ],
          hasMore: true,
        ),
      );
      await current;
      final more = cubit.loadMore();
      repository.requests[3].result.complete(
        ProductPage(items: [], hasMore: false),
      );
      await more;
      final failed = cubit.updateQuery(const ProductQuery(search: 'failed'));
      repository.requests[4].result.completeError(StateError('query failed'));
      await failed;
      expect(service.recorded, [
        {
          'name': 'product_search',
          'parameters': {'result_count': 1},
        },
      ]);
    },
  );

  test(
    'favorites logs real membership changes only after persistence succeeds',
    () async {
      final storage = MemoryFavorites()..gate = Completer<void>();
      final cubit = FavoritesCubit(
        initialUserId: 'test-user',
        favoritesRepository: storage,
        productRepository: products,
        analytics: analytics,
      );
      addTearDown(cubit.close);
      final adding = cubit.add('cream');
      await storage.saving.future;
      expect(service.events, isEmpty);
      storage.gate?.complete();
      await adding;
      await cubit.add('cream');
      await cubit.remove('cream');
      await cubit.remove('cream');
      await cubit.add('missing');
      storage.fail = true;
      await cubit.add('cream');
      expect(service.recorded, [
        {
          'name': 'favorite_add',
          'parameters': {'product_id': 'cream'},
        },
        {
          'name': 'favorite_remove',
          'parameters': {'product_id': 'cream'},
        },
      ]);
    },
  );

  test(
    'cart_add follows persisted additions including increments, excluding stock and storage failures',
    () async {
      final storage = MemoryCart()..gate = Completer<void>();
      final cubit = CartCubit(
        cartRepository: storage,
        productRepository: products,
        analytics: analytics,
      );
      addTearDown(cubit.close);
      final adding = cubit.addProduct('cream');
      await storage.saving.future;
      expect(service.events, isEmpty);
      storage.gate?.complete();
      await adding;
      await cubit.incrementQuantity('cream');
      await cubit.addProduct('cream');
      await cubit.addProduct('cream'); // Stock limit.
      await cubit.decrementQuantity('cream');
      storage.fail = true;
      await cubit.addProduct('cream');
      expect(service.events.length, 3);
      expect(
        service.events.every(
          (event) =>
              event.name == 'cart_add' && event.parameters['quantity'] == 1,
        ),
        isTrue,
      );
    },
  );

  test(
    'login/logout record only persisted success, never credentials or restore',
    () async {
      final storage = MemoryAuth()..gate = Completer<void>();
      final cubit = AuthCubit(repository: storage, analytics: analytics);
      addTearDown(cubit.close);
      await cubit.restore();
      await cubit.login(email: demoEmail, password: 'wrong');
      expect(service.events, isEmpty);
      final login = cubit.login(email: demoEmail, password: demoPassword);
      await storage.saving.future;
      expect(service.events, isEmpty);
      storage.gate?.complete();
      await login;
      storage.fail = true;
      await cubit.logout();
      expect(service.events.length, 1);
      storage.fail = false;
      await cubit.logout();
      storage.fail = true;
      await cubit.login(email: demoEmail, password: demoPassword);
      expect(service.recorded, [
        {
          'name': 'login',
          'parameters': {'method': 'demo'},
        },
        {'name': 'logout', 'parameters': {}},
      ]);
      expect(service.events.toString(), isNot(contains(demoEmail)));
      expect(service.events.toString(), isNot(contains(demoPassword)));
    },
  );

  test(
    'slow or failed analytics cannot delay or fail successful business operations',
    () async {
      service.gate = Completer<void>();
      service.fail = true;
      final auth = AuthCubit(repository: MemoryAuth(), analytics: analytics);
      final cart = CartCubit(
        cartRepository: MemoryCart(),
        productRepository: products,
        analytics: analytics,
      );
      final catalog = CatalogCubit(repository: products, analytics: analytics);
      addTearDown(auth.close);
      addTearDown(cart.close);
      addTearDown(catalog.close);
      await auth.login(email: demoEmail, password: demoPassword);
      await cart.addProduct('cream');
      await catalog.updateQuery(const ProductQuery(search: 'Cream'));
      expect(auth.state.session, isA<AuthAuthenticated>());
      expect(cart.state.operationStatus, isA<CartOperationSuccess>());
      expect(catalog.state.status, isA<CatalogSuccess>());
      expect(service.gate?.isCompleted, isFalse);
      service.gate?.complete();
      await Future<void>.delayed(Duration.zero);
    },
  );
}

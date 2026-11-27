import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';
import 'package:shopflow/features/cart/data/repositories/shared_preferences_cart_repository.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';

class MemoryPreferences extends Fake implements SharedPreferencesAsync {
  final values = <String, String>{};
  final failures = <String>{};

  @override
  Future<String?> getString(String key) async {
    if (failures.contains('read')) throw StateError('read failed');
    return values[key];
  }

  @override
  Future<void> setString(String key, String value) async {
    if (failures.contains('write')) throw StateError('write failed');
    values[key] = value;
  }
}

final class LookupRepository implements ProductRepository {
  LookupRepository(List<Product> products)
    : delegate = MockProductRepository(products: products);
  final MockProductRepository delegate;
  final requestedIds = <String>[];

  @override
  Future<Product?> getProductById(String id) {
    requestedIds.add(id);
    return delegate.getProductById(id);
  }

  @override
  Future<ProductPage> getProducts(ProductQuery query) =>
      throw StateError('Cart must not query catalog pages');
}

Product product(String id, {int stock = 5, int price = 101}) => Product(
  id: id,
  name: 'Demo $id',
  price: price,
  categoryId: 'skin',
  stock: stock,
  thumbnailPath: 'assets/$id.webp',
  createdAt: DateTime.utc(2026),
);

void main() {
  late MemoryPreferences preferences;
  late LookupRepository catalog;
  late SharedPreferencesCartRepository repository;
  const key = SharedPreferencesCartRepository.storageKey;

  setUp(() {
    preferences = MemoryPreferences();
    catalog = LookupRepository([
      product('cream'),
      product('sold-out', stock: 0),
    ]);
    repository = SharedPreferencesCartRepository(
      preferences: preferences,
      productRepository: catalog,
    );
  });

  test(
    'missing saved cart returns empty without catalog queries or writes',
    () async {
      final cart = await repository.load();
      expect(cart.items, isEmpty);
      expect(catalog.requestedIds, isEmpty);
      expect(preferences.values, isEmpty);
    },
  );

  test(
    'save stores only IDs and integer quantities under the cart key',
    () async {
      preferences.values['other-setting'] = 'keep';
      final cart = Cart()
          .addProduct(product('cream'))
          .addProduct(product('cream'));
      await repository.save(cart);

      expect(jsonDecode(preferences.values[key] ?? ''), {'cream': 2});
      expect(preferences.values['other-setting'], 'keep');
      expect(catalog.requestedIds, isEmpty);
    },
  );

  test(
    'restore discards invalid lines, resolves IDs once and persists stock caps',
    () async {
      preferences.values[key] = jsonEncode({
        'cream': 99,
        'sold-out': 1,
        'missing': 2,
        'zero': 0,
        'negative': -1,
        'fraction': 1.5,
        'text': '2',
        'null': null,
        '': 1,
      });

      final cart = await repository.load();

      expect(cart.quantities, {'cream': 5});
      expect(cart.totalAmount, 505);
      expect(catalog.requestedIds, ['cream', 'sold-out', 'missing']);
      expect(jsonDecode(preferences.values[key] ?? ''), {'cream': 5});
    },
  );

  test(
    'new repository and Cubit restore persisted quantities with current price and stock',
    () async {
      final first = CartCubit(
        cartRepository: repository,
        productRepository: catalog,
      );
      await first.addProduct('cream');
      await first.incrementQuantity('cream');
      await first.close();

      final currentCatalog = LookupRepository([
        product('cream', stock: 1, price: 777),
      ]);
      final restarted = CartCubit(
        cartRepository: SharedPreferencesCartRepository(
          preferences: preferences,
          productRepository: currentCatalog,
        ),
        productRepository: currentCatalog,
      );
      addTearDown(restarted.close);
      await restarted.restore();

      expect(restarted.state.items.single.quantity, 1);
      expect(restarted.state.totalItemCount, 1);
      expect(restarted.state.totalAmount, 777);
      expect(currentCatalog.requestedIds, ['cream']);
    },
  );

  test(
    'saving an empty cart removes saved lines on the next restore',
    () async {
      await repository.save(Cart().addProduct(product('cream')));
      await repository.save(Cart());
      expect((await repository.load()).items, isEmpty);
    },
  );

  for (final malformed in ['not-json', '[]', 'null', '42']) {
    test('malformed payload $malformed fails without overwriting it', () async {
      preferences.values[key] = malformed;
      await expectLater(repository.load(), throwsFormatException);
      expect(preferences.values[key], malformed);
    });
  }

  test('storage read and write errors propagate to the caller', () async {
    preferences.failures.add('read');
    await expectLater(repository.load(), throwsStateError);
    preferences.failures.remove('read');
    preferences.failures.add('write');
    await expectLater(repository.save(Cart()), throwsStateError);
  });

  test(
    'failure to persist normalized restoration is not reported as success',
    () async {
      preferences.values[key] = '{"cream":99}';
      preferences.failures.add('write');
      await expectLater(repository.load(), throwsStateError);
      expect(preferences.values[key], '{"cream":99}');
    },
  );

  test(
    'indexed lookup preserves product identity and reports missing IDs',
    () async {
      final original = product('cream');
      final source = [original];
      final indexed = MockProductRepository(products: source);
      source.clear();
      expect(await indexed.getProductById('cream'), same(original));
      expect(await indexed.getProductById('cream'), same(original));
      expect(await indexed.getProductById('missing'), isNull);
    },
  );
}

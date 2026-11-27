import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/entities/cart_item.dart';

Product product({String id = 'cream', int price = 101, int stock = 3}) =>
    Product(
      id: id,
      name: 'Demo $id',
      price: price,
      categoryId: 'skincare',
      stock: stock,
      thumbnailPath: 'assets/$id.webp',
      createdAt: DateTime.utc(2026),
    );

void main() {
  test('empty cart has zero integer IRR total and item count', () {
    final cart = Cart();
    expect(cart.items, isEmpty);
    expect(cart.totalItemCount, 0);
    expect(cart.totalAmount, 0);
  });

  test('adding the same product increments one line up to stock', () {
    final item = product();
    final original = Cart();
    final cart = original.addProduct(item).addProduct(item).addProduct(item);

    expect(original.items, isEmpty);
    expect(cart.items, hasLength(1));
    expect(cart.items.single.quantity, 3);
    expect(() => cart.addProduct(item), throwsA(isA<CartRuleViolation>()));
    expect(
      () => cart.incrementQuantity(item),
      throwsA(isA<CartRuleViolation>()),
    );
  });

  test('out-of-stock products cannot be added', () {
    expect(
      () => Cart().addProduct(product(stock: 0)),
      throwsA(isA<CartRuleViolation>()),
    );
  });

  test('increment, decrement and removal obey quantity boundaries', () {
    final item = product();
    var cart = Cart().addProduct(item).incrementQuantity(item);
    expect(cart.items.single.quantity, 2);
    cart = cart.decrementQuantity(item.id);
    expect(cart.items.single.quantity, 1);
    expect(cart.decrementQuantity(item.id).items, isEmpty);
    expect(cart.removeProduct(item.id).items, isEmpty);
    expect(cart.removeProduct('missing'), cart);
    expect(
      () => Cart().incrementQuantity(item),
      throwsA(isA<CartRuleViolation>()),
    );
    expect(
      () => Cart().decrementQuantity(item.id),
      throwsA(isA<CartRuleViolation>()),
    );
  });

  test('totals count quantities, not lines, without rounding IRR', () {
    final cart = Cart(
      items: [
        CartItem(product: product(price: 101), quantity: 3),
        CartItem(
          product: product(id: 'shampoo', price: 2000000001),
          quantity: 2,
        ),
      ],
    );

    expect(cart.totalItemCount, 5);
    expect(cart.totalAmount, 4000000305);
    expect(cart.totalAmount, isA<int>());
  });

  test(
    'reconciliation uses current prices and caps or discards invalid quantities',
    () {
      final cart = Cart.reconcile(
        {'cream': 99, 'sold-out': 1, 'missing': 2, 'zero': 0, 'negative': -1},
        [
          product(price: 777, stock: 2),
          product(id: 'sold-out', stock: 0),
          product(id: 'zero'),
          product(id: 'negative'),
        ],
      );

      expect(cart.quantities, {'cream': 2});
      expect(cart.totalAmount, 1554);
    },
  );

  test(
    'CartItem rejects zero, negative and excessive quantities at runtime',
    () {
      for (final quantity in [0, -1, 4]) {
        expect(
          () => CartItem(product: product(), quantity: quantity),
          throwsArgumentError,
        );
      }
      expect(
        () => CartItem(product: product(stock: 0), quantity: 1),
        throwsArgumentError,
      );
      expect(
        () => CartItem(product: product(stock: -1), quantity: 1),
        throwsArgumentError,
      );
    },
  );

  test('cart rejects duplicate product IDs', () {
    expect(
      () => Cart(
        items: [
          CartItem(product: product(), quantity: 1),
          CartItem(product: product(), quantity: 2),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('cart defensively copies items and exposes immutable collections', () {
    final items = [CartItem(product: product(), quantity: 1)];
    final cart = Cart(items: items);
    items.clear();

    expect(cart.items, hasLength(1));
    expect(() => cart.items.clear(), throwsUnsupportedError);
    expect(() => cart.quantities['cream'] = 2, throwsUnsupportedError);
  });

  test('cart equality compares quantities and current product values', () {
    final cart = Cart().addProduct(product());
    final equalCart = Cart().addProduct(product());
    expect(cart, equalCart);
    expect(cart.hashCode, equalCart.hashCode);
    expect(cart, isNot(Cart().addProduct(product(price: 999))));
    expect(cart, isNot(cart.incrementQuantity(product())));
  });
}

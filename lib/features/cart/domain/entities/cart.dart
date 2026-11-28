import 'package:equatable/equatable.dart';

import '../../../../core/errors/app_message_code.dart';
import '../../../catalog/domain/entities/product.dart';
import 'cart_item.dart';

final class CartRuleViolation implements Exception {
  const CartRuleViolation(this.code);

  final AppMessageCode code;
}

final class Cart extends Equatable {
  Cart({List<CartItem> items = const []})
    : items = List<CartItem>.unmodifiable(items) {
    if (this.items.map((item) => item.product.id).toSet().length !=
        this.items.length) {
      throw ArgumentError('Cart must not contain duplicate product IDs');
    }
  }

  factory Cart.reconcile(
    Map<String, int> quantities,
    Iterable<Product> products,
  ) {
    final items = <CartItem>[];
    for (final product in products) {
      final quantity = quantities[product.id];
      if (quantity == null || quantity < 1 || !product.isAvailable) continue;
      items.add(
        CartItem(
          product: product,
          quantity: quantity > product.stock ? product.stock : quantity,
        ),
      );
    }
    return Cart(items: items);
  }

  final List<CartItem> items;

  int get totalItemCount =>
      items.fold(0, (total, item) => total + item.quantity);
  int get totalAmount =>
      items.fold(0, (total, item) => total + item.totalAmount);
  Map<String, int> get quantities => Map<String, int>.unmodifiable({
    for (final item in items) item.product.id: item.quantity,
  });

  Cart addProduct(Product product) {
    final index = items.indexWhere((item) => item.product.id == product.id);
    final quantity = index < 0 ? 1 : items[index].quantity + 1;
    return _setQuantity(product, quantity);
  }

  Cart incrementQuantity(Product product) {
    final item = _requireItem(product.id);
    return _setQuantity(product, item.quantity + 1);
  }

  Cart decrementQuantity(String productId) {
    final item = _requireItem(productId);
    return item.quantity == 1
        ? removeProduct(productId)
        : _setQuantity(item.product, item.quantity - 1);
  }

  Cart removeProduct(String productId) =>
      Cart(items: items.where((item) => item.product.id != productId).toList());

  CartItem _requireItem(String productId) {
    final index = items.indexWhere((item) => item.product.id == productId);
    if (index < 0) throw const CartRuleViolation(AppMessageCode.cartNotInCart);
    return items[index];
  }

  Cart _setQuantity(Product product, int quantity) {
    if (!product.isAvailable) {
      throw const CartRuleViolation(AppMessageCode.cartOutOfStock);
    }
    if (quantity > product.stock) {
      throw const CartRuleViolation(AppMessageCode.cartQuantityExceedsStock);
    }
    final replacement = CartItem(product: product, quantity: quantity);
    final index = items.indexWhere((item) => item.product.id == product.id);
    final updated = List<CartItem>.of(items);
    if (index < 0) {
      updated.add(replacement);
    } else {
      updated[index] = replacement;
    }
    return Cart(items: updated);
  }

  @override
  List<Object?> get props => [items];
}

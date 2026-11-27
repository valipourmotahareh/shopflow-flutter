import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/domain/repositories/product_repository.dart';
import '../../domain/entities/cart.dart';
import '../../domain/repositories/cart_repository.dart';

final class SharedPreferencesCartRepository implements CartRepository {
  SharedPreferencesCartRepository({
    SharedPreferencesAsync? preferences,
    required ProductRepository productRepository,
  }) : _preferences = preferences,
       _productRepository = productRepository;

  static const storageKey = 'shopflow.cart.v1';
  SharedPreferencesAsync? _preferences;
  SharedPreferencesAsync get _storage =>
      _preferences ??= SharedPreferencesAsync();
  final ProductRepository _productRepository;

  @override
  Future<Cart> load() async {
    final raw = await _storage.getString(storageKey);
    if (raw == null) return Cart();

    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Expected cart product IDs and quantities');
    }

    final quantities = <String, int>{};
    final products = <Product>[];
    for (final entry in decoded.entries) {
      final quantity = entry.value;
      if (entry.key.isEmpty || quantity is! int || quantity < 1) continue;
      quantities[entry.key] = quantity;
      final product = await _productRepository.getProductById(entry.key);
      if (product != null) products.add(product);
    }

    final cart = Cart.reconcile(quantities, products);
    // Persist normalization so removed or capped lines stay corrected on restart.
    if (raw != jsonEncode(cart.quantities)) await save(cart);
    return cart;
  }

  @override
  Future<void> save(Cart cart) =>
      _storage.setString(storageKey, jsonEncode(cart.quantities));
}

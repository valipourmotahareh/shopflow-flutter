import '../entities/cart.dart';

abstract interface class CartRepository {
  Future<Cart> load();
  Future<void> save(Cart cart);
}

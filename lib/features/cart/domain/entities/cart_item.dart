import 'package:equatable/equatable.dart';

import '../../../catalog/domain/entities/product.dart';

final class CartItem extends Equatable {
  CartItem({required this.product, required this.quantity}) {
    if (quantity < 1 || quantity > product.stock) {
      throw ArgumentError.value(
        quantity,
        'quantity',
        'Must be within product stock',
      );
    }
  }

  final Product product;
  final int quantity;

  int get totalAmount => product.price * quantity;

  @override
  List<Object?> get props => [product, quantity];
}

import '../../../../core/errors/app_message_code.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_item.dart';

sealed class CartStatus extends Equatable {
  const CartStatus();

  @override
  List<Object?> get props => const [];
}

final class CartInitial extends CartStatus {
  const CartInitial();
}

final class CartLoading extends CartStatus {
  const CartLoading();
}

final class CartReady extends CartStatus {
  const CartReady();
}

final class CartFailure extends CartStatus {
  const CartFailure(this.code);

  final AppMessageCode code;

  @override
  List<Object?> get props => [code];
}

enum CartOperation { add, remove, increment, decrement }

sealed class CartOperationStatus extends Equatable {
  const CartOperationStatus();

  @override
  List<Object?> get props => const [];
}

final class CartOperationIdle extends CartOperationStatus {
  const CartOperationIdle();
}

final class CartOperationLoading extends CartOperationStatus {
  const CartOperationLoading(this.operation, this.productId);

  final CartOperation operation;
  final String productId;

  @override
  List<Object?> get props => [operation, productId];
}

final class CartOperationSuccess extends CartOperationStatus {
  const CartOperationSuccess(this.operation, this.productId);

  final CartOperation operation;
  final String productId;

  @override
  List<Object?> get props => [operation, productId];
}

final class CartOperationFailure extends CartOperationStatus {
  const CartOperationFailure(this.operation, this.productId, this.code);

  final CartOperation operation;
  final String productId;
  final AppMessageCode code;

  @override
  List<Object?> get props => [operation, productId, code];
}

final class CartState extends Equatable {
  CartState({
    Cart? cart,
    this.status = const CartInitial(),
    this.operationStatus = const CartOperationIdle(),
  }) : cart = cart ?? Cart();

  final Cart cart;
  final CartStatus status;
  final CartOperationStatus operationStatus;

  List<CartItem> get items => cart.items;
  int get totalItemCount => cart.totalItemCount;
  int get totalAmount => cart.totalAmount;

  CartState copyWith({
    Cart? cart,
    CartStatus? status,
    CartOperationStatus? operationStatus,
  }) => CartState(
    cart: cart ?? this.cart,
    status: status ?? this.status,
    operationStatus: operationStatus ?? this.operationStatus,
  );

  @override
  List<Object?> get props => [cart, status, operationStatus];
}

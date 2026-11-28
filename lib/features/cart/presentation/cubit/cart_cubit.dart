import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/cart_text.dart';
import '../../../../core/localization/app_text.dart';
import '../../../../core/telemetry/analytics.dart';

import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/domain/repositories/product_repository.dart';
import '../../domain/entities/cart.dart';
import '../../domain/repositories/cart_repository.dart';
import 'cart_state.dart';

final class CartCubit extends Cubit<CartState> {
  CartCubit({
    required CartRepository cartRepository,
    required ProductRepository productRepository,
    Analytics analytics = const Analytics(),
  }) : _analytics = analytics,
       _cartRepository = cartRepository,
       _productRepository = productRepository,
       super(CartState());

  final CartRepository _cartRepository;
  final ProductRepository _productRepository;
  final Analytics _analytics;
  Future<void> _pending = Future<void>.value();
  bool _restored = false;
  bool _closing = false;

  Future<void> restore() => _enqueue(() async {
    await _restore();
  });

  Future<void> addProduct(String productId) =>
      _mutate(CartOperation.add, productId);
  Future<void> removeProduct(String productId) =>
      _mutate(CartOperation.remove, productId);
  Future<void> incrementQuantity(String productId) =>
      _mutate(CartOperation.increment, productId);
  Future<void> decrementQuantity(String productId) =>
      _mutate(CartOperation.decrement, productId);

  Future<void> _enqueue(Future<void> Function() action) {
    if (_closing || isClosed) return Future<void>.value();
    final result = _pending.then((_) => action());
    // Keep the queue usable even if an unexpected error reaches the caller.
    _pending = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<bool> _restore() async {
    _restored = false;
    emit(
      state.copyWith(
        status: const CartLoading(),
        operationStatus: const CartOperationIdle(),
      ),
    );
    try {
      final cart = await _cartRepository.load();
      _restored = true;
      emit(state.copyWith(cart: cart, status: const CartReady()));
      return true;
    } catch (_) {
      emit(
        state.copyWith(
          status: const CartFailure(
            CartText.restoreFailed,
          ),
        ),
      );
      return false;
    }
  }

  Future<void> _mutate(
    CartOperation operation,
    String productId,
  ) => _enqueue(() async {
    // Restore before the first mutation so an early tap cannot overwrite a saved cart.
    if (!_restored && !await _restore()) return;
    emit(
      state.copyWith(
        operationStatus: CartOperationLoading(operation, productId),
      ),
    );

    try {
      final updated = switch (operation) {
        CartOperation.add => state.cart.addProduct(
          await _requireProduct(productId),
        ),
        CartOperation.remove => state.cart.removeProduct(productId),
        CartOperation.increment => state.cart.incrementQuantity(
          await _requireProduct(productId),
        ),
        CartOperation.decrement => state.cart.decrementQuantity(productId),
      };
      await _cartRepository.save(updated);
      emit(
        state.copyWith(
          cart: updated,
          operationStatus: CartOperationSuccess(operation, productId),
        ),
      );
      if (operation == CartOperation.add ||
          operation == CartOperation.increment) {
        _analytics.track(
          AnalyticsEvent.cartAdd,
          parameters: {'product_id': productId, 'quantity': 1},
        );
      }
    } on CartRuleViolation catch (error) {
      emit(
        state.copyWith(
          operationStatus: CartOperationFailure(
            operation,
            productId,
            error.message,
          ),
        ),
      );
    } catch (_) {
      // A failed nontransactional write may have reached storage. Re-read before
      // the next action instead of overwriting a potentially newer snapshot.
      _restored = false;
      emit(
        state.copyWith(
          operationStatus: CartOperationFailure(
            operation,
            productId,
            CartText.operationFailed,
          ),
        ),
      );
    }
  });

  Future<Product> _requireProduct(String productId) async {
    final product = await _productRepository.getProductById(productId);
    if (product == null) throw const CartRuleViolation(AppText.productNotFound);
    return product;
  }

  @override
  Future<void> close() async {
    _closing = true;
    // Accepted operations finish persisting before their owner is disposed.
    await _pending;
    await super.close();
  }
}

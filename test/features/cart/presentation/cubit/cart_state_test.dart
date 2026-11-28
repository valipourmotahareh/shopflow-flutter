import 'package:shopflow/core/errors/app_message_code.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_state.dart';

Product product() => Product(
  id: 'cream',
  name: 'Demo cream',
  price: 101,
  categoryId: 'skin',
  stock: 2,
  thumbnailPath: 'assets/cream.webp',
  createdAt: DateTime.utc(2026),
);

void main() {
  test('initial state has empty immutable cart and idle operation', () {
    final state = CartState();
    expect(state.status, const CartInitial());
    expect(state.operationStatus, const CartOperationIdle());
    expect(state.totalItemCount, 0);
    expect(state.totalAmount, 0);
    expect(() => state.items.clear(), throwsUnsupportedError);
  });

  test('state equality includes cart, status and operation payloads', () {
    final state = CartState(
      cart: Cart().addProduct(product()),
      status: const CartReady(),
    );
    final equivalent = CartState(
      cart: Cart().addProduct(product()),
      status: const CartReady(),
    );
    expect(state, equivalent);
    expect(state.hashCode, equivalent.hashCode);
    expect(state.copyWith(), state);
    expect(state.copyWith(cart: Cart()), isNot(state));
    expect(state.copyWith(status: const CartLoading()), isNot(state));
    expect(
      state.copyWith(
        operationStatus: const CartOperationLoading(CartOperation.add, 'cream'),
      ),
      isNot(state),
    );
  });

  test(
    'copyWith clears an operation failure while preserving loaded products',
    () {
      final state = CartState(
        cart: Cart().addProduct(product()),
        status: const CartReady(),
        operationStatus: const CartOperationFailure(
          CartOperation.add,
          'cream',
          AppMessageCode.cartRestoreFailed,
        ),
      );
      final copy = state.copyWith(operationStatus: const CartOperationIdle());
      expect(copy.cart, state.cart);
      expect(copy.status, state.status);
      expect(copy.operationStatus, const CartOperationIdle());
      expect(state.operationStatus, isA<CartOperationFailure>());
      expect(copy.copyWith(cart: Cart()).items, isEmpty);
    },
  );

  test('typed failures compare messages, operation and product ID', () {
    expect(
      const CartFailure(AppMessageCode.cartRestoreFailed),
      CartFailure(AppMessageCode.cartRestoreFailed),
    );
    expect(
      const CartFailure(AppMessageCode.cartRestoreFailed),
      isNot(const CartFailure(AppMessageCode.cartOperationFailed)),
    );
    const failure = CartOperationFailure(
      CartOperation.add,
      'cream',
      AppMessageCode.cartRestoreFailed,
    );
    expect(
      failure,
      CartOperationFailure(
        CartOperation.add,
        'cream',
        AppMessageCode.cartRestoreFailed,
      ),
    );
    expect(
      failure,
      isNot(
        const CartOperationFailure(
          CartOperation.remove,
          'cream',
          AppMessageCode.cartRestoreFailed,
        ),
      ),
    );
    expect(
      failure,
      isNot(
        const CartOperationFailure(
          CartOperation.add,
          'shampoo',
          AppMessageCode.cartRestoreFailed,
        ),
      ),
    );
    expect(
      failure,
      isNot(
        const CartOperationFailure(
          CartOperation.add,
          'cream',
          AppMessageCode.cartOperationFailed,
        ),
      ),
    );
    expect(
      const CartOperationLoading(CartOperation.add, 'cream'),
      isNot(const CartOperationSuccess(CartOperation.add, 'cream')),
    );
  });
}

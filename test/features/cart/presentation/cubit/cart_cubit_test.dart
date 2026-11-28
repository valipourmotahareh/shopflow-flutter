import 'package:shopflow/core/errors/app_message_code.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/repositories/cart_repository.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_state.dart';

final class ControlledCartRepository implements CartRepository {
  Cart stored = Cart();
  int reads = 0;
  int writes = 0;
  int activeWrites = 0;
  int maxConcurrentWrites = 0;
  bool failRead = false;
  int failedWritesRemaining = 0;
  bool commitBeforeFailure = false;
  Completer<void>? readGate;
  Completer<void>? writeGate;
  final readStarted = Completer<void>();
  final writeStarted = Completer<void>();

  @override
  Future<Cart> load() async {
    reads++;
    if (!readStarted.isCompleted) readStarted.complete();
    await readGate?.future;
    if (failRead) throw StateError('read failed');
    return stored;
  }

  @override
  Future<void> save(Cart cart) async {
    writes++;
    activeWrites++;
    if (activeWrites > maxConcurrentWrites) maxConcurrentWrites = activeWrites;
    if (!writeStarted.isCompleted) writeStarted.complete();
    try {
      await writeGate?.future;
      if (failedWritesRemaining > 0) {
        failedWritesRemaining--;
        if (commitBeforeFailure) stored = cart;
        throw StateError('write failed');
      }
      stored = cart;
    } finally {
      activeWrites--;
    }
  }
}

Product product(String id, {int stock = 100, int price = 101}) => Product(
  id: id,
  name: 'Demo $id',
  price: price,
  categoryId: 'skin',
  stock: stock,
  thumbnailPath: 'assets/$id.webp',
  createdAt: DateTime.utc(2026),
);

void main() {
  late ControlledCartRepository repository;
  late MockProductRepository catalog;
  late CartCubit cubit;

  setUp(() {
    repository = ControlledCartRepository();
    catalog = MockProductRepository(
      products: [
        product('cream'),
        product('shampoo', price: 251),
        product('sold-out', stock: 0),
        product('limited', stock: 1),
      ],
    );
    cubit = CartCubit(cartRepository: repository, productRepository: catalog);
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'restore transitions initial to loading to ready with existing quantities',
    () async {
      expect(cubit.state.status, const CartInitial());
      repository.stored = Cart().addProduct(product('cream'));
      repository.readGate = Completer<void>();

      final restoring = cubit.restore();
      await repository.readStarted.future;
      expect(cubit.state.status, const CartLoading());
      repository.readGate?.complete();
      await restoring;

      expect(cubit.state.status, const CartReady());
      expect(cubit.state.operationStatus, const CartOperationIdle());
      expect(cubit.state.cart, repository.stored);
    },
  );

  test(
    'add, repeated add, increment, decrement and remove persist integer totals',
    () async {
      await cubit.addProduct('cream');
      await cubit.addProduct('cream');
      await cubit.incrementQuantity('cream');
      await cubit.addProduct('shampoo');
      expect(cubit.state.items, hasLength(2));
      expect(cubit.state.totalItemCount, 4);
      expect(cubit.state.totalAmount, 554);
      expect(repository.stored, cubit.state.cart);

      await cubit.decrementQuantity('cream');
      expect(cubit.state.items.first.quantity, 2);
      await cubit.removeProduct('cream');
      expect(cubit.state.totalAmount, 251);
      await cubit.decrementQuantity('shampoo');
      expect(cubit.state.items, isEmpty);
      expect(repository.stored.items, isEmpty);
      expect(
        cubit.state.operationStatus,
        const CartOperationSuccess(CartOperation.decrement, 'shampoo'),
      );
      expect(repository.reads, 1);
    },
  );

  test('missing and out-of-stock products fail without persisting', () async {
    for (final id in ['sold-out', 'missing']) {
      await cubit.addProduct(id);
      expect(
        cubit.state.operationStatus,
        isA<CartOperationFailure>()
            .having((s) => s.operation, 'operation', CartOperation.add)
            .having((s) => s.productId, 'productId', id)
            .having((s) => s.code, 'code', isA<AppMessageCode>()),
      );
      expect(cubit.state.items, isEmpty);
    }
    expect(repository.writes, 0);
    expect(cubit.state.status, const CartReady());
  });

  test(
    'stock-limit failure retains the last confirmed cart and operation identity',
    () async {
      await cubit.addProduct('limited');
      final previous = cubit.state.cart;
      await cubit.incrementQuantity('limited');
      expect(cubit.state.cart, previous);
      expect(
        cubit.state.operationStatus,
        const CartOperationFailure(
          CartOperation.increment,
          'limited',
          AppMessageCode.cartQuantityExceedsStock,
        ),
      );
      await cubit.addProduct('limited');
      expect(cubit.state.cart, previous);
      expect(repository.writes, 1);
    },
  );

  test('rapid additions never exceed a one-item stock limit', () async {
    await Future.wait(List.generate(10, (_) => cubit.addProduct('limited')));

    expect(cubit.state.cart.quantities, {'limited': 1});
    expect(repository.stored.quantities, {'limited': 1});
    expect(repository.writes, 1);
    expect(cubit.state.operationStatus, isA<CartOperationFailure>());
  });

  test(
    'a queued action still succeeds after the previous write fails',
    () async {
      repository.failedWritesRemaining = 1;

      await Future.wait([
        cubit.addProduct('cream'),
        cubit.addProduct('shampoo'),
      ]);

      expect(cubit.state.cart.quantities, {'shampoo': 1});
      expect(repository.stored, cubit.state.cart);
      expect(repository.reads, 2);
      expect(
        cubit.state.operationStatus,
        const CartOperationSuccess(CartOperation.add, 'shampoo'),
      );
    },
  );

  test(
    'rapid actions serialize writes, restore once and preserve order without lost updates',
    () async {
      final item = product('cream');
      repository.stored = Cart().addProduct(item).addProduct(item);
      repository.writeGate = Completer<void>();

      final actions = [
        for (var i = 0; i < 20; i++) cubit.addProduct('cream'),
        for (var i = 0; i < 10; i++) cubit.incrementQuantity('cream'),
        for (var i = 0; i < 5; i++) cubit.decrementQuantity('cream'),
        cubit.addProduct('shampoo'),
      ];
      await repository.writeStarted.future;
      expect(cubit.state.items.single.quantity, 2);
      expect(
        cubit.state.operationStatus,
        const CartOperationLoading(CartOperation.add, 'cream'),
      );
      expect(repository.writes, 1);
      repository.writeGate?.complete();
      await Future.wait(actions);

      expect(cubit.state.cart.quantities, {'cream': 27, 'shampoo': 1});
      expect(cubit.state.totalItemCount, 28);
      expect(cubit.state.totalAmount, 2978);
      expect(repository.stored, cubit.state.cart);
      expect(repository.maxConcurrentWrites, 1);
      expect(repository.reads, 1);
      expect(repository.writes, 36);
    },
  );

  test(
    'failed persistence keeps products and reports failure; retry rereads before updating',
    () async {
      await cubit.addProduct('cream');
      final previous = cubit.state.cart;
      repository.failedWritesRemaining = 1;

      await cubit.incrementQuantity('cream');

      expect(cubit.state.cart, previous);
      expect(repository.stored, previous);
      expect(cubit.state.status, const CartReady());
      expect(cubit.state.operationStatus, isA<CartOperationFailure>());
      await cubit.incrementQuantity('cream');
      expect(repository.reads, 2);
      expect(cubit.state.items.single.quantity, 2);
      expect(
        cubit.state.operationStatus,
        const CartOperationSuccess(CartOperation.increment, 'cream'),
      );
    },
  );

  test(
    'ambiguous nontransactional write is reread before subsequent actions',
    () async {
      await cubit.addProduct('cream');
      repository.failedWritesRemaining = 1;
      repository.commitBeforeFailure = true;
      await cubit.incrementQuantity('cream');
      expect(cubit.state.items.single.quantity, 1);
      expect(repository.stored.items.single.quantity, 2);
      expect(cubit.state.operationStatus, isA<CartOperationFailure>());

      await cubit.incrementQuantity('cream');

      expect(cubit.state.items.single.quantity, 3);
      expect(repository.stored.items.single.quantity, 3);
      expect(repository.reads, 2);
    },
  );

  test(
    'restore failure blocks mutations and retry does not overwrite saved cart',
    () async {
      repository.stored = Cart()
          .addProduct(product('cream'))
          .addProduct(product('cream'));
      repository.failRead = true;
      await cubit.addProduct('cream');
      expect(
        cubit.state.status,
        isA<CartFailure>().having((s) => s.code, 'code', isA<AppMessageCode>()),
      );
      expect(repository.writes, 0);

      repository.failRead = false;
      await cubit.addProduct('cream');
      expect(cubit.state.items.single.quantity, 3);
      expect(repository.stored.items.single.quantity, 3);
    },
  );

  test(
    'failed explicit restoration retains visible cart and can retry',
    () async {
      await cubit.addProduct('cream');
      final previous = cubit.state.cart;
      repository.failRead = true;
      await cubit.restore();
      expect(cubit.state.status, isA<CartFailure>());
      expect(cubit.state.cart, previous);
      repository.failRead = false;
      await cubit.restore();
      expect(cubit.state.status, const CartReady());
      expect(cubit.state.cart, previous);
    },
  );

  test(
    'restoration queued between mutations cannot replace newer changes',
    () async {
      await Future.wait([
        cubit.addProduct('cream'),
        cubit.restore(),
        cubit.incrementQuantity('cream'),
      ]);
      expect(cubit.state.items.single.quantity, 2);
      expect(repository.stored, cubit.state.cart);
    },
  );

  test(
    'closing waits for accepted writes and refuses additional actions',
    () async {
      repository.writeGate = Completer<void>();
      final action = cubit.addProduct('cream');
      await repository.writeStarted.future;
      final closing = cubit.close();
      await cubit.addProduct('shampoo');
      repository.writeGate?.complete();
      await action;
      await closing;

      expect(repository.stored.quantities, {'cream': 1});
      expect(cubit.isClosed, isTrue);
      await cubit.restore();
      expect(repository.reads, 1);
      expect(repository.writes, 1);
    },
  );
}

import 'package:shopflow/core/errors/app_message_code.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_state.dart';

import '../../favorites_test_fixtures.dart';

void main() {
  late MemoryPreferences preferences;
  late LookupOnlyProductRepository products;
  late FavoritesCubit cubit;
  final key = SharedPreferencesFavoritesRepository.storageKeyForUser(
    'test-user',
  );

  setUp(() {
    preferences = MemoryPreferences();
    products = LookupOnlyProductRepository([
      favoriteProduct('cream'),
      favoriteProduct('shampoo'),
    ]);
    cubit = FavoritesCubit(
      initialUserId: 'test-user',
      favoritesRepository: SharedPreferencesFavoritesRepository(
        userId: 'test-user',
        preferences: preferences,
        productRepository: products,
      ),
      productRepository: products,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'restore transitions initial/loading/ready without publishing unknown membership',
    () async {
      preferences.values[key] = ['cream'];
      preferences.control.readGate = Completer<void>();
      expect(cubit.state.status, const FavoritesInitial());

      final loading = cubit.restore();
      await preferences.control.readStarted.future;
      expect(cubit.state.status, const FavoritesLoading());
      preferences.control.readGate?.complete();
      await loading;

      expect(cubit.state.status, const FavoritesReady());
      expect(cubit.state.isFavorite('cream'), isTrue);
      expect(cubit.state.operationStatus, const FavoritesOperationIdle());
    },
  );

  test(
    'add and remove are idempotent and toggle maintains unique saved IDs',
    () async {
      await cubit.add('cream');
      await cubit.add('cream');
      expect(cubit.state.favorites.products.keys, ['cream']);
      expect(preferences.control.writes, 1);
      await cubit.toggle('cream');
      expect(cubit.state.isFavorite('cream'), isFalse);
      await cubit.toggle('cream');
      await cubit.add('shampoo');
      await cubit.remove('cream');
      await cubit.remove('cream');
      expect(cubit.state.favorites.products.keys, ['shampoo']);
      expect(preferences.values[key], ['shampoo']);
      expect(preferences.control.reads, 1);
    },
  );

  test(
    'rapid toggles serialize writes and preserve already confirmed state while saving',
    () async {
      preferences.values[key] = ['cream'];
      preferences.control.writeGate = Completer<void>();
      final actions = [
        for (var i = 0; i < 20; i++) cubit.toggle('cream'),
        cubit.add('shampoo'),
      ];

      await preferences.control.writeStarted.future;
      expect(cubit.state.isFavorite('cream'), isTrue);
      expect(
        cubit.state.operationStatus,
        const FavoritesOperationLoading(FavoritesOperation.remove, 'cream'),
      );
      expect(preferences.control.writes, 1);
      preferences.control.writeGate?.complete();
      await Future.wait(actions);

      expect(cubit.state.favorites.products.keys, ['cream', 'shampoo']);
      expect(preferences.values[key], ['cream', 'shampoo']);
      expect(preferences.control.reads, 1);
      expect(preferences.control.writes, 21);
      expect(preferences.control.maxConcurrentWrites, 1);
    },
  );

  test('mixed rapid actions use the result of each preceding action', () async {
    await Future.wait([
      cubit.add('cream'),
      cubit.add('shampoo'),
      cubit.remove('cream'),
      cubit.toggle('cream'),
      cubit.toggle('shampoo'),
    ]);
    expect(cubit.state.favorites.products.keys, ['cream']);
    expect(preferences.values[key], ['cream']);
  });

  for (final operation in FavoritesOperation.values) {
    test(
      'failed $operation preserves successful membership and explicit retry is safe',
      () async {
        preferences.values[key] = ['cream'];
        await cubit.restore();
        final previous = cubit.state.favorites;
        preferences.control.failedWritesRemaining = 1;
        final id = operation == FavoritesOperation.add ? 'shampoo' : 'cream';

        await cubit.retryOperation(operation, id);

        expect(cubit.state.favorites, previous);
        expect(cubit.state.status, const FavoritesReady());
        expect(
          cubit.state.operationStatus,
          FavoritesOperationFailure(
            operation,
            id,
            AppMessageCode.favoritesSaveFailed,
          ),
        );
        expect(preferences.values[key], ['cream']);
        await cubit.retryOperation(operation, id);
        expect(
          cubit.state.operationStatus,
          FavoritesOperationSuccess(operation, id),
        );
        expect(cubit.state.isFavorite(id), operation == FavoritesOperation.add);
        expect(preferences.control.reads, 2);
      },
    );
  }

  test(
    'retry after an ambiguous committed write does not accidentally toggle it off',
    () async {
      preferences.control.failedWritesRemaining = 1;
      preferences.control.commitBeforeFailure = true;
      await cubit.toggle('cream');
      expect(cubit.state.isFavorite('cream'), isFalse);
      expect(preferences.values[key], ['cream']);
      expect(cubit.state.operationStatus, isA<FavoritesOperationFailure>());

      await cubit.retryOperation(FavoritesOperation.add, 'cream');

      expect(cubit.state.isFavorite('cream'), isTrue);
      expect(preferences.values[key], ['cream']);
      expect(preferences.control.writes, 1);
    },
  );

  test('the queue remains usable after a failed write', () async {
    preferences.control.failedWritesRemaining = 1;
    await Future.wait([cubit.add('cream'), cubit.add('shampoo')]);
    expect(cubit.state.favorites.products.keys, ['shampoo']);
    expect(preferences.values[key], ['shampoo']);
    expect(preferences.control.reads, 2);
  });

  test(
    'restore failure blocks writes and a later action retries restoration first',
    () async {
      preferences.values[key] = ['cream'];
      preferences.control.failRead = true;
      await cubit.add('shampoo');
      expect(cubit.state.status, isA<FavoritesFailure>());
      expect(preferences.control.writes, 0);

      preferences.control.failRead = false;
      await cubit.add('shampoo');
      expect(cubit.state.favorites.products.keys, ['cream', 'shampoo']);
      expect(preferences.values[key], ['cream', 'shampoo']);
    },
  );

  test('a failed explicit restore retains already visible products', () async {
    await cubit.add('cream');
    final previous = cubit.state.favorites;
    preferences.control.failRead = true;
    await cubit.restore();
    expect(cubit.state.favorites, previous);
    expect(cubit.state.status, isA<FavoritesFailure>());
    preferences.control.failRead = false;
    await cubit.restore();
    expect(cubit.state.status, const FavoritesReady());
  });

  test(
    'missing products are not added and lookup failures are not mislabeled as write failures',
    () async {
      await cubit.add('missing');
      expect(
        cubit.state.operationStatus,
        const FavoritesOperationFailure(
          FavoritesOperation.add,
          'missing',
          AppMessageCode.appProductNotFound,
        ),
      );
      products.failLookup = true;
      await cubit.add('cream');
      expect(
        cubit.state.operationStatus,
        const FavoritesOperationFailure(
          FavoritesOperation.add,
          'cream',
          AppMessageCode.favoritesProductLoadFailed,
        ),
      );
      expect(preferences.control.writes, 0);
    },
  );

  test('new Cubit restores the saved IDs using current products', () async {
    await cubit.add('cream');
    await cubit.close();
    final current = LookupOnlyProductRepository([
      favoriteProduct('cream', price: 999),
    ]);
    final restarted = FavoritesCubit(
      initialUserId: 'test-user',
      favoritesRepository: SharedPreferencesFavoritesRepository(
        userId: 'test-user',
        preferences: preferences,
        productRepository: current,
      ),
      productRepository: current,
    );
    addTearDown(restarted.close);
    await restarted.restore();
    expect(restarted.state.isFavorite('cream'), isTrue);
    expect(restarted.state.favorites.products['cream']?.price, 999);
  });

  test('queued restoration cannot replace newer mutations', () async {
    await Future.wait([
      cubit.add('cream'),
      cubit.restore(),
      cubit.add('shampoo'),
    ]);
    expect(cubit.state.favorites.products.keys, ['cream', 'shampoo']);
    expect(preferences.values[key], ['cream', 'shampoo']);
  });

  test(
    'closing drains accepted writes and rejects additional actions',
    () async {
      preferences.control.writeGate = Completer<void>();
      final adding = cubit.add('cream');
      await preferences.control.writeStarted.future;
      final closing = cubit.close();
      await cubit.add('shampoo');
      preferences.control.writeGate?.complete();
      await adding;
      await closing;
      expect(preferences.values[key], ['cream']);
      expect(cubit.isClosed, isTrue);
      await cubit.restore();
      expect(preferences.control.reads, 1);
    },
  );
}

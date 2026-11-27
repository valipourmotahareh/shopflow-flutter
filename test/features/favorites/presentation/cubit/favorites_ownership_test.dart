import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_state.dart';

import '../../favorites_test_fixtures.dart';

void main() {
  test(
    'guest mutations and restore cannot read or write account favorites',
    () async {
      final preferences = MemoryPreferences();
      final products = LookupOnlyProductRepository([favoriteProduct('cream')]);
      final cubit = FavoritesCubit(
        favoritesRepository: SharedPreferencesFavoritesRepository(
          userId: 'alice',
          preferences: preferences,
          productRepository: products,
        ),
        productRepository: products,
      );
      addTearDown(cubit.close);
      await cubit.restore();
      await cubit.add('cream');
      await cubit.remove('cream');
      await cubit.toggle('cream');
      expect(cubit.state.status, const FavoritesGuest());
      expect(cubit.state.favorites.products, isEmpty);
      expect(preferences.control.reads, 0);
      expect(preferences.control.writes, 0);
      expect(products.requestedIds, isEmpty);
    },
  );

  test(
    'account snapshots survive logout and restart, and unowned legacy IDs stay quarantined',
    () async {
      final preferences = MemoryPreferences();
      final products = LookupOnlyProductRepository([
        favoriteProduct('cream'),
        favoriteProduct('shampoo'),
      ]);
      preferences.values[SharedPreferencesFavoritesRepository.storageKey] = [
        'shampoo',
      ];
      SharedPreferencesFavoritesRepository repository(String id) =>
          SharedPreferencesFavoritesRepository(
            userId: id,
            preferences: preferences,
            productRepository: products,
          );
      final cubit = FavoritesCubit(
        favoritesRepository: repository('alice'),
        repositoryForUser: repository,
        productRepository: products,
      );
      addTearDown(cubit.close);
      await cubit.setUser('alice');
      expect(cubit.state.favorites.products, isEmpty);
      await cubit.add('cream');
      await cubit.setUser(null);
      expect(cubit.state.userId, isNull);
      expect(cubit.state.favorites.products, isEmpty);
      await cubit.setUser('bob');
      expect(cubit.state.favorites.products, isEmpty);
      await cubit.add('shampoo');
      await cubit.setUser('alice');
      expect(cubit.state.favorites.products.keys, ['cream']);
      expect((await repository('bob').load()).products.keys, ['shampoo']);
      expect((await repository('alice').load()).products.keys, ['cream']);
      expect(
        preferences.values[SharedPreferencesFavoritesRepository.storageKey],
        ['shampoo'],
      );
    },
  );

  test(
    'logout during a pending write clears active data immediately and cannot contaminate the next user',
    () async {
      final preferences = MemoryPreferences();
      final products = LookupOnlyProductRepository([favoriteProduct('cream')]);
      SharedPreferencesFavoritesRepository repository(String id) =>
          SharedPreferencesFavoritesRepository(
            userId: id,
            preferences: preferences,
            productRepository: products,
          );
      final cubit = FavoritesCubit(
        favoritesRepository: repository('alice'),
        repositoryForUser: repository,
        productRepository: products,
      );
      addTearDown(cubit.close);
      await cubit.setUser('alice');
      preferences.control.writeGate = Completer<void>();
      final write = cubit.add('cream');
      await preferences.control.writeStarted.future;
      await cubit.setUser(null);
      expect(cubit.state.status, const FavoritesGuest());
      expect(cubit.state.favorites.products, isEmpty);
      final switchUser = cubit.setUser('bob');
      expect(cubit.state.userId, 'bob');
      expect(cubit.state.favorites.products, isEmpty);
      preferences.control.writeGate?.complete();
      await write;
      await switchUser;
      expect(cubit.state.userId, 'bob');
      expect(cubit.state.favorites.products, isEmpty);
      expect((await repository('alice').load()).products.keys, ['cream']);
      expect((await repository('bob').load()).products, isEmpty);
    },
  );
  test(
    'a stale restore cannot publish another account and adapter construction fails closed',
    () async {
      final preferences = MemoryPreferences();
      final products = LookupOnlyProductRepository([
        favoriteProduct('cream'),
        favoriteProduct('shampoo'),
      ]);
      preferences.values[SharedPreferencesFavoritesRepository.storageKeyForUser(
        'alice',
      )] = [
        'cream',
      ];
      preferences.values[SharedPreferencesFavoritesRepository.storageKeyForUser(
        'bob',
      )] = [
        'shampoo',
      ];
      bool broken = false;
      SharedPreferencesFavoritesRepository repository(String id) {
        if (broken) throw StateError('adapter construction failed');
        return SharedPreferencesFavoritesRepository(
          userId: id,
          preferences: preferences,
          productRepository: products,
        );
      }

      final cubit = FavoritesCubit(
        repositoryForUser: repository,
        productRepository: products,
      );
      addTearDown(cubit.close);
      preferences.control.readGate = Completer<void>();
      final alice = cubit.setUser('alice');
      await preferences.control.readStarted.future;
      final bob = cubit.setUser('bob');
      expect(cubit.state.userId, 'bob');
      expect(cubit.state.favorites.products, isEmpty);
      preferences.control.readGate?.complete();
      await alice;
      await bob;
      expect(cubit.state.favorites.products.keys, ['shampoo']);
      broken = true;
      await cubit.setUser('alice');
      expect(cubit.state.userId, 'alice');
      expect(cubit.state.favorites.products, isEmpty);
      expect(cubit.state.status, isA<FavoritesFailure>());
      broken = false;
      await cubit.restore();
      expect(cubit.state.favorites.products.keys, ['cream']);
    },
  );
}

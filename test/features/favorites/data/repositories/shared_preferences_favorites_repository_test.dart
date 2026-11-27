import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'package:shopflow/features/favorites/domain/entities/favorites.dart';

import '../../favorites_test_fixtures.dart';

void main() {
  late MemoryPreferences preferences;
  late LookupOnlyProductRepository products;
  late SharedPreferencesFavoritesRepository repository;
  final key = SharedPreferencesFavoritesRepository.storageKeyForUser(
    'test-user',
  );

  setUp(() {
    preferences = MemoryPreferences();
    products = LookupOnlyProductRepository([
      favoriteProduct('cream'),
      favoriteProduct('sold-out', stock: 0),
    ]);
    repository = SharedPreferencesFavoritesRepository(
      userId: 'test-user',
      preferences: preferences,
      productRepository: products,
    );
  });

  test('no stored IDs returns empty without lookups or writes', () async {
    expect((await repository.load()).products, isEmpty);
    expect(products.requestedIds, isEmpty);
    expect(preferences.control.writes, 0);
  });

  test(
    'save persists only unique IDs without touching other preferences',
    () async {
      preferences.values['other-setting'] = ['keep'];
      await repository.save(
        Favorites(
          products: [favoriteProduct('cream'), favoriteProduct('cream')],
        ),
      );
      expect(preferences.values[key], ['cream']);
      expect(preferences.values['other-setting'], ['keep']);
    },
  );

  test(
    'restore ignores missing/empty IDs, deduplicates and keeps out-of-stock favorites',
    () async {
      preferences.values[key] = ['cream', 'missing', 'cream', '', 'sold-out'];

      final favorites = await repository.load();

      expect(favorites.products.keys, ['cream', 'sold-out']);
      expect(products.requestedIds, ['cream', 'missing', 'sold-out']);
      expect(preferences.values[key], ['cream', 'sold-out']);
      expect(preferences.control.writes, 1);
    },
  );

  test(
    'a new repository restores current products from persisted IDs after restart',
    () async {
      await repository.save(Favorites(products: [favoriteProduct('cream')]));
      final updated = favoriteProduct('cream', price: 999, stock: 0);
      final restarted = SharedPreferencesFavoritesRepository(
        userId: 'test-user',
        preferences: preferences,
        productRepository: LookupOnlyProductRepository([updated]),
      );

      final restored = await restarted.load();

      expect(restored.products['cream'], same(updated));
      expect(preferences.control.writes, 1);
    },
  );

  test('an empty snapshot removes saved IDs on subsequent restore', () async {
    await repository.save(Favorites(products: [favoriteProduct('cream')]));
    await repository.save(Favorites());
    expect((await repository.load()).products, isEmpty);
  });

  test(
    'read and write errors propagate instead of returning success',
    () async {
      preferences.control.failRead = true;
      await expectLater(repository.load(), throwsStateError);
      preferences.control.failRead = false;
      preferences.control.failedWritesRemaining = 1;
      await expectLater(repository.save(Favorites()), throwsStateError);
    },
  );

  test('lookup failure does not erase persisted IDs', () async {
    preferences.values[key] = ['cream'];
    products.failLookup = true;
    await expectLater(repository.load(), throwsStateError);
    expect(preferences.values[key], ['cream']);
    expect(preferences.control.writes, 0);
  });

  test(
    'failed cleanup is reported rather than silently accepting an unsaved normalized list',
    () async {
      preferences.values[key] = ['cream', 'missing'];
      preferences.control.failedWritesRemaining = 1;
      await expectLater(repository.load(), throwsStateError);
      expect(preferences.values[key], ['cream', 'missing']);
    },
  );
}

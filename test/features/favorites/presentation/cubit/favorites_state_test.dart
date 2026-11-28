import 'package:shopflow/core/errors/app_message_code.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/favorites/domain/entities/favorites.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_state.dart';

import '../../favorites_test_fixtures.dart';

void main() {
  test(
    'membership is unique, immutable and independent from input mutation',
    () {
      final input = [favoriteProduct('cream'), favoriteProduct('cream')];
      final favorites = Favorites(products: input);
      input.clear();
      expect(favorites.products.keys, ['cream']);
      expect(() => favorites.products.clear(), throwsUnsupportedError);
      expect(favorites.remove('cream').products, isEmpty);
      expect(favorites.contains('cream'), isTrue);
      expect(favorites.add(favoriteProduct('cream')).products, hasLength(1));
    },
  );

  test(
    'value equality includes current product data and every state dimension',
    () {
      final favorites = Favorites(products: [favoriteProduct('cream')]);
      final equal = Favorites(products: [favoriteProduct('cream')]);
      expect(favorites, equal);
      expect(favorites.hashCode, equal.hashCode);
      expect(
        favorites,
        isNot(Favorites(products: [favoriteProduct('cream', price: 999)])),
      );
      final state = FavoritesState(
        favorites: favorites,
        status: const FavoritesReady(),
      );
      expect(
        state,
        FavoritesState(favorites: equal, status: const FavoritesReady()),
      );
      expect(state.copyWith(), state);
      expect(state.copyWith(favorites: Favorites()), isNot(state));
      expect(state.copyWith(status: const FavoritesLoading()), isNot(state));
      expect(
        state.copyWith(
          operationStatus: const FavoritesOperationLoading(
            FavoritesOperation.add,
            'cream',
          ),
        ),
        isNot(state),
      );
    },
  );

  test(
    'copyWith resets errors through typed statuses while preserving favorites',
    () {
      final state = FavoritesState(
        favorites: Favorites(products: [favoriteProduct('cream')]),
        status: const FavoritesFailure(AppMessageCode.favoritesRestoreFailed),
        operationStatus: const FavoritesOperationFailure(
          FavoritesOperation.remove,
          'cream',
          AppMessageCode.favoritesSaveFailed,
        ),
      );
      final copy = state.copyWith(
        status: const FavoritesReady(),
        operationStatus: const FavoritesOperationIdle(),
      );
      expect(copy.favorites, state.favorites);
      expect(copy.isFavorite('cream'), isTrue);
      expect(copy.status, const FavoritesReady());
      expect(copy.operationStatus, const FavoritesOperationIdle());
      expect(copy.copyWith(favorites: Favorites()).favorites.products, isEmpty);
    },
  );

  test('typed errors compare message, operation and product ID', () {
    expect(
      const FavoritesFailure(AppMessageCode.favoritesRestoreFailed),
      FavoritesFailure(AppMessageCode.favoritesRestoreFailed),
    );
    expect(
      const FavoritesFailure(AppMessageCode.favoritesRestoreFailed),
      isNot(const FavoritesFailure(AppMessageCode.favoritesSaveFailed)),
    );
    const failure = FavoritesOperationFailure(
      FavoritesOperation.add,
      'cream',
      AppMessageCode.favoritesRestoreFailed,
    );
    expect(
      failure,
      FavoritesOperationFailure(
        FavoritesOperation.add,
        'cream',
        AppMessageCode.favoritesRestoreFailed,
      ),
    );
    expect(
      failure,
      isNot(
        const FavoritesOperationFailure(
          FavoritesOperation.remove,
          'cream',
          AppMessageCode.favoritesRestoreFailed,
        ),
      ),
    );
    expect(
      failure,
      isNot(
        const FavoritesOperationFailure(
          FavoritesOperation.add,
          'other',
          AppMessageCode.favoritesRestoreFailed,
        ),
      ),
    );
    expect(
      failure,
      isNot(
        const FavoritesOperationFailure(
          FavoritesOperation.add,
          'cream',
          AppMessageCode.favoritesSaveFailed,
        ),
      ),
    );
  });
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/telemetry/analytics.dart';

import '../../../catalog/domain/repositories/product_repository.dart';
import '../../domain/repositories/favorites_repository.dart';
import 'favorites_state.dart';

final class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({
    required FavoritesRepository favoritesRepository,
    required ProductRepository productRepository,
    Analytics analytics = const Analytics(),
  }) : _analytics = analytics,
       _favoritesRepository = favoritesRepository,
       _productRepository = productRepository,
       super(FavoritesState());

  final FavoritesRepository _favoritesRepository;
  final ProductRepository _productRepository;
  final Analytics _analytics;
  Future<void> _pending = Future<void>.value();
  bool _restored = false;
  bool _closing = false;

  Future<void> restore() => _enqueue(() async {
    await _restore();
  });
  Future<void> add(String productId) => _change(productId, true);
  Future<void> remove(String productId) => _change(productId, false);
  Future<void> toggle(String productId) => _change(productId, null);

  Future<void> retryOperation(FavoritesOperation operation, String productId) =>
      operation == FavoritesOperation.add ? add(productId) : remove(productId);

  Future<void> _enqueue(Future<void> Function() action) {
    if (_closing || isClosed) return Future<void>.value();
    final result = _pending.then((_) => action());
    // Recover the queue without changing the result returned to its caller.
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
        status: const FavoritesLoading(),
        operationStatus: const FavoritesOperationIdle(),
      ),
    );
    try {
      final favorites = await _favoritesRepository.load();
      _restored = true;
      emit(
        state.copyWith(favorites: favorites, status: const FavoritesReady()),
      );
      return true;
    } catch (_) {
      emit(
        state.copyWith(
          status: const FavoritesFailure(
            'بازیابی علاقه‌مندی‌ها انجام نشد. دوباره تلاش کنید.',
          ),
        ),
      );
      return false;
    }
  }

  Future<void> _change(String productId, bool? shouldAdd) => _enqueue(() async {
    if (!_restored && !await _restore()) return;
    final adding = shouldAdd ?? !state.isFavorite(productId);
    final operation = adding
        ? FavoritesOperation.add
        : FavoritesOperation.remove;
    emit(
      state.copyWith(
        operationStatus: FavoritesOperationLoading(operation, productId),
      ),
    );
    var persisting = false;
    try {
      final wasFavorite = state.isFavorite(productId);
      var updated = state.favorites;
      if (adding) {
        final product = await _productRepository.getProductById(productId);
        if (product == null) {
          emit(
            state.copyWith(
              operationStatus: FavoritesOperationFailure(
                operation,
                productId,
                'محصول پیدا نشد.',
              ),
            ),
          );
          return;
        }
        updated = updated.add(product);
      } else {
        updated = updated.remove(productId);
      }
      if (updated != state.favorites) {
        persisting = true;
        await _favoritesRepository.save(updated);
      }
      emit(
        state.copyWith(
          favorites: updated,
          operationStatus: FavoritesOperationSuccess(operation, productId),
        ),
      );
      if (wasFavorite != adding) {
        _analytics.track(
          adding ? AnalyticsEvent.favoriteAdd : AnalyticsEvent.favoriteRemove,
          parameters: {'product_id': productId},
        );
      }
    } catch (_) {
      // Re-read before the next operation: a nontransactional write can fail
      // after storage has already changed, so cached membership is uncertain.
      _restored = false;
      emit(
        state.copyWith(
          operationStatus: FavoritesOperationFailure(
            operation,
            productId,
            persisting
                ? 'ذخیرهٔ علاقه‌مندی‌ها انجام نشد. دوباره تلاش کنید.'
                : 'دریافت اطلاعات محصول انجام نشد. دوباره تلاش کنید.',
          ),
        ),
      );
    }
  });

  @override
  Future<void> close() async {
    _closing = true;
    await _pending;
    await super.close();
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/favorites_text.dart';
import '../../../../core/localization/app_text.dart';
import '../../../../core/telemetry/analytics.dart';

import '../../../catalog/domain/repositories/product_repository.dart';
import '../../domain/repositories/favorites_repository.dart';
import 'favorites_state.dart';

final class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({
    FavoritesRepository? favoritesRepository,
    required ProductRepository productRepository,
    Analytics analytics = const Analytics(),
    String? initialUserId,
    FavoritesRepository Function(String userId)? repositoryForUser,
  }) : _analytics = analytics,
       _repositoryForUser =
           repositoryForUser ??
           (favoritesRepository == null
               ? throw ArgumentError(
                   'A favorites repository factory is required',
                 )
               : ((_) => favoritesRepository)),
       _userId = initialUserId,
       _activeRepository = initialUserId == null
           ? null
           : (repositoryForUser?.call(initialUserId) ?? favoritesRepository),
       _productRepository = productRepository,
       super(
         FavoritesState(
           userId: initialUserId,
           status: initialUserId == null
               ? const FavoritesGuest()
               : const FavoritesInitial(),
         ),
       );

  final FavoritesRepository Function(String userId) _repositoryForUser;
  FavoritesRepository? _activeRepository;
  String? _userId;
  int _sessionVersion = 0;
  Future<void> _binding = Future<void>.value();

  Future<void> setUser(String? userId) {
    if (_closing || isClosed) return Future<void>.value();
    if (userId != null && userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId');
    }
    if (userId == _userId) return _binding;
    _userId = userId;
    _sessionVersion++;
    _restored = false;
    _activeRepository = null;
    emit(
      FavoritesState(
        userId: userId,
        status: userId == null
            ? const FavoritesGuest()
            : const FavoritesInitial(),
      ),
    );
    _binding = userId == null ? Future<void>.value() : restore();
    return _binding;
  }

  final ProductRepository _productRepository;
  final Analytics _analytics;
  Future<void> _pending = Future<void>.value();
  bool _restored = false;
  bool _closing = false;

  Future<void> restore() {
    final version = _sessionVersion;
    return _enqueue(() async {
      if (version == _sessionVersion) await _restore();
    });
  }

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
    final userId = _userId;
    final version = _sessionVersion;
    if (userId == null) return false;
    _restored = false;
    emit(
      state.copyWith(
        status: const FavoritesLoading(),
        operationStatus: const FavoritesOperationIdle(),
      ),
    );
    try {
      final repository = _activeRepository ??= _repositoryForUser(userId);
      final favorites = await repository.load();
      if (version != _sessionVersion) return false;
      _restored = true;
      emit(
        state.copyWith(favorites: favorites, status: const FavoritesReady()),
      );
      return true;
    } catch (_) {
      if (version != _sessionVersion) return false;
      emit(
        state.copyWith(
          status: const FavoritesFailure(
            FavoritesText.restoreFailed,
          ),
        ),
      );
      return false;
    }
  }

  Future<void> _change(String productId, bool? shouldAdd) {
    final version = _sessionVersion;
    return _enqueue(() async {
      if (version != _sessionVersion) return;
      if (_userId == null) {
        emit(
          state.copyWith(
            operationStatus: FavoritesOperationFailure(
              shouldAdd == false
                  ? FavoritesOperation.remove
                  : FavoritesOperation.add,
              productId,
              FavoritesText.signInRequired,
            ),
          ),
        );
        return;
      }
      if (!_restored && !await _restore()) return;
      if (version != _sessionVersion) return;
      final repository = _activeRepository;
      if (repository == null) return;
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
          if (version != _sessionVersion) return;
          if (product == null) {
            emit(
              state.copyWith(
                operationStatus: FavoritesOperationFailure(
                  operation,
                  productId,
                  AppText.productNotFound,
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
          await repository.save(updated);
        }
        if (version != _sessionVersion) return;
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
        if (version != _sessionVersion) return;
        // Re-read before the next operation: a nontransactional write can fail
        // after storage has already changed, so cached membership is uncertain.
        _restored = false;
        emit(
          state.copyWith(
            operationStatus: FavoritesOperationFailure(
              operation,
              productId,
              persisting
                  ? FavoritesText.saveFailed
                  : FavoritesText.productLoadFailed,
            ),
          ),
        );
      }
    });
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _pending;
    await super.close();
  }
}

import 'package:equatable/equatable.dart';

import '../../domain/entities/favorites.dart';

sealed class FavoritesStatus extends Equatable {
  const FavoritesStatus();

  @override
  List<Object?> get props => const [];
}

final class FavoritesGuest extends FavoritesStatus {
  const FavoritesGuest();
}

final class FavoritesInitial extends FavoritesStatus {
  const FavoritesInitial();
}

final class FavoritesLoading extends FavoritesStatus {
  const FavoritesLoading();
}

final class FavoritesReady extends FavoritesStatus {
  const FavoritesReady();
}

final class FavoritesFailure extends FavoritesStatus {
  const FavoritesFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

enum FavoritesOperation { add, remove }

sealed class FavoritesOperationStatus extends Equatable {
  const FavoritesOperationStatus();

  @override
  List<Object?> get props => const [];
}

final class FavoritesOperationIdle extends FavoritesOperationStatus {
  const FavoritesOperationIdle();
}

final class FavoritesOperationLoading extends FavoritesOperationStatus {
  const FavoritesOperationLoading(this.operation, this.productId);

  final FavoritesOperation operation;
  final String productId;

  @override
  List<Object?> get props => [operation, productId];
}

final class FavoritesOperationSuccess extends FavoritesOperationStatus {
  const FavoritesOperationSuccess(this.operation, this.productId);

  final FavoritesOperation operation;
  final String productId;

  @override
  List<Object?> get props => [operation, productId];
}

final class FavoritesOperationFailure extends FavoritesOperationStatus {
  const FavoritesOperationFailure(this.operation, this.productId, this.message);

  final FavoritesOperation operation;
  final String productId;
  final String message;

  @override
  List<Object?> get props => [operation, productId, message];
}

final class FavoritesState extends Equatable {
  FavoritesState({
    Favorites? favorites,
    this.userId,
    this.status = const FavoritesInitial(),
    this.operationStatus = const FavoritesOperationIdle(),
  }) : favorites = favorites ?? Favorites();

  final String? userId;
  final Favorites favorites;
  final FavoritesStatus status;
  final FavoritesOperationStatus operationStatus;

  bool isFavorite(String productId) => favorites.contains(productId);

  FavoritesState copyWith({
    Favorites? favorites,
    String? userId,
    bool clearUserId = false,
    FavoritesStatus? status,
    FavoritesOperationStatus? operationStatus,
  }) => FavoritesState(
    favorites: favorites ?? this.favorites,
    userId: clearUserId ? null : userId ?? this.userId,
    status: status ?? this.status,
    operationStatus: operationStatus ?? this.operationStatus,
  );

  @override
  List<Object?> get props => [userId, favorites, status, operationStatus];
}

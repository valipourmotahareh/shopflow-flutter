import '../../../../core/errors/app_message_code.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/product.dart';
import '../../domain/models/product_query.dart';

sealed class CatalogStatus extends Equatable {
  const CatalogStatus();

  @override
  List<Object?> get props => const [];
}

final class CatalogInitial extends CatalogStatus {
  const CatalogInitial();
}

final class CatalogLoading extends CatalogStatus {
  const CatalogLoading();
}

final class CatalogSuccess extends CatalogStatus {
  const CatalogSuccess();
}

final class CatalogEmpty extends CatalogStatus {
  const CatalogEmpty();
}

final class CatalogFailure extends CatalogStatus {
  const CatalogFailure(this.code);

  final AppMessageCode code;

  @override
  List<Object?> get props => [code];
}

sealed class PaginationStatus extends Equatable {
  const PaginationStatus();

  @override
  List<Object?> get props => const [];
}

final class PaginationIdle extends PaginationStatus {
  const PaginationIdle();
}

final class PaginationLoading extends PaginationStatus {
  const PaginationLoading();
}

final class PaginationFailure extends PaginationStatus {
  const PaginationFailure(this.code);

  final AppMessageCode code;

  @override
  List<Object?> get props => [code];
}

final class CatalogState extends Equatable {
  CatalogState({
    this.status = const CatalogInitial(),
    this.paginationStatus = const PaginationIdle(),
    this.query = const ProductQuery(),
    List<Product> products = const [],
    this.hasMore = false,
    this.totalCount = 0,
  }) : products = List<Product>.unmodifiable(products);

  const CatalogState._({
    required this.status,
    required this.paginationStatus,
    required this.query,
    required this.products,
    required this.hasMore,
    required this.totalCount,
  });

  final CatalogStatus status;
  final PaginationStatus paginationStatus;
  final ProductQuery query;
  final List<Product> products;
  final bool hasMore;
  final int totalCount;

  CatalogState copyWith({
    CatalogStatus? status,
    PaginationStatus? paginationStatus,
    ProductQuery? query,
    List<Product>? products,
    bool? hasMore,
    int? totalCount,
  }) => CatalogState._(
    status: status ?? this.status,
    paginationStatus: paginationStatus ?? this.paginationStatus,
    query: query ?? this.query,
    products: products == null
        ? this.products
        : List<Product>.unmodifiable(products),
    hasMore: hasMore ?? this.hasMore,
    totalCount: totalCount ?? this.totalCount,
  );

  @override
  List<Object?> get props => [
    status,
    paginationStatus,
    query,
    products,
    hasMore,
    totalCount,
  ];
}

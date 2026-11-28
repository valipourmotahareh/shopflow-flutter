import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/catalog_text.dart';
import '../../../../core/telemetry/analytics.dart';

import '../../domain/models/product_query.dart';
import '../../domain/repositories/product_repository.dart';
import 'catalog_state.dart';

final class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit({
    required ProductRepository repository,
    Analytics analytics = const Analytics(),
  }) : _analytics = analytics,
       _repository = repository,
       super(CatalogState());

  final ProductRepository _repository;
  final Analytics _analytics;
  int _queryVersion = 0;

  Future<void> loadInitial() => updateQuery(state.query);

  /// Replaces all criteria, including nullable filters, and starts at page one.
  Future<void> updateQuery(ProductQuery query) async {
    if (isClosed) return;

    final version = ++_queryVersion;
    final firstPageQuery = query.copyWith(page: 1);
    emit(CatalogState(status: const CatalogLoading(), query: firstPageQuery));

    try {
      final page = await _repository.getProducts(firstPageQuery);
      if (isClosed || version != _queryVersion) return;

      emit(
        state.copyWith(
          status: page.items.isEmpty
              ? const CatalogEmpty()
              : const CatalogSuccess(),
          products: page.items,
          hasMore: page.hasMore,
          totalCount: page.totalCount,
        ),
      );
      final search = firstPageQuery.search?.trim() ?? '';
      if (search.isNotEmpty) {
        // Never send raw user-entered search text, which may contain PII.
        _analytics.track(
          AnalyticsEvent.productSearch,
          parameters: {'result_count': page.totalCount},
        );
      }
    } catch (_) {
      if (isClosed || version != _queryVersion) return;

      emit(
        state.copyWith(
          status: const CatalogFailure(
            CatalogText.loadFailed,
          ),
        ),
      );
    }
  }

  Future<void> loadMore() async {
    if (isClosed ||
        state.status is! CatalogSuccess ||
        state.paginationStatus is PaginationLoading ||
        !state.hasMore ||
        state.products.isEmpty) {
      return;
    }

    final previous = state;
    final version = _queryVersion;
    final nextQuery = previous.query.copyWith(page: previous.query.page + 1);
    emit(state.copyWith(paginationStatus: const PaginationLoading()));

    try {
      final page = await _repository.getProducts(nextQuery);
      if (isClosed || version != _queryVersion) return;

      emit(
        state.copyWith(
          paginationStatus: const PaginationIdle(),
          query: nextQuery,
          products: [...previous.products, ...page.items],
          hasMore: page.hasMore,
          totalCount: page.totalCount,
        ),
      );
    } catch (_) {
      if (isClosed || version != _queryVersion) return;

      // Keep the last successful page so retry requests the same next page.
      emit(
        state.copyWith(
          paginationStatus: const PaginationFailure(
            CatalogText.loadMoreFailed,
          ),
        ),
      );
    }
  }
}

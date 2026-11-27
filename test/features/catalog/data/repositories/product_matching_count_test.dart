import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_state.dart';

void main() {
  test(
    'matching total is computed before pagination, including empty pages beyond the end',
    () async {
      final repository = MockProductRepository(
        products: List.generate(
          40,
          (i) => Product(
            id: '$i',
            name: 'item $i',
            price: i * 100,
            categoryId: i.isEven ? 'skincare' : 'haircare',
            stock: 1,
            thumbnailPath: 'fixture.webp',
            createdAt: DateTime.utc(2026),
          ),
        ),
      );
      for (final pageNumber in [1, 2]) {
        final page = await repository.getProducts(
          ProductQuery(page: pageNumber),
        );
        expect(page.items.length, 20);
        expect(page.totalCount, 40);
        expect(page.hasMore, pageNumber == 1);
      }
      const query = ProductQuery(
        search: 'item',
        categoryId: 'skincare',
        minPrice: 1000,
        maxPrice: 3000,
      );
      final first = await repository.getProducts(query);
      final beyond = await repository.getProducts(query.copyWith(page: 3));
      expect(first.totalCount, 11);
      expect(first.items.length, 11);
      expect(first.hasMore, isFalse);
      expect(beyond.items, isEmpty);
      expect(beyond.totalCount, 11);
      expect(beyond.hasMore, isFalse);
      final empty = await repository.getProducts(
        const ProductQuery(search: 'missing'),
      );
      expect(empty.totalCount, 0);
      expect(empty.items, isEmpty);
    },
  );

  test(
    'catalog count participates in equality and status changes reuse immutable product snapshots',
    () {
      final state = CatalogState(totalCount: 40);
      expect(state, isNot(CatalogState(totalCount: 41)));
      final loading = state.copyWith(
        paginationStatus: const PaginationLoading(),
      );
      expect(loading.products, same(state.products));
      expect(loading.totalCount, 40);
      expect(() => loading.products.clear(), throwsUnsupportedError);
    },
  );
}

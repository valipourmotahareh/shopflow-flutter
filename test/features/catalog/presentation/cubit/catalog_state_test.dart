import 'package:shopflow/core/errors/app_message_code.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_state.dart';

Product product({
  String id = '1',
  String name = 'Demo cream',
  int price = 100,
  String categoryId = 'skin',
  int stock = 1,
  String thumbnailPath = 'assets/cream.webp',
  DateTime? createdAt,
}) => Product(
  id: id,
  name: name,
  price: price,
  categoryId: categoryId,
  stock: stock,
  thumbnailPath: thumbnailPath,
  createdAt: createdAt ?? DateTime.utc(2026),
);

void main() {
  test('defaults to initial catalog and idle pagination', () {
    final state = CatalogState();

    expect(state.status, const CatalogInitial());
    expect(state.paginationStatus, const PaginationIdle());
    expect(state.products, isEmpty);
    expect(state.query, const ProductQuery());
    expect(state.hasMore, isFalse);
  });

  test(
    'equal states compare product values and independent query instances',
    () {
      final first = CatalogState(products: [product()], query: ProductQuery());
      final second = CatalogState(products: [product()], query: ProductQuery());

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first.copyWith(), first);
    },
  );

  test('every composite state field participates in equality', () {
    final state = CatalogState(products: [product()]);

    for (final changed in [
      state.copyWith(status: const CatalogLoading()),
      state.copyWith(paginationStatus: const PaginationLoading()),
      state.copyWith(query: const ProductQuery(page: 2)),
      state.copyWith(products: []),
      state.copyWith(hasMore: true),
    ]) {
      expect(changed, isNot(state));
    }
  });

  test('every product field and product ordering participate in equality', () {
    final state = CatalogState(products: [product()]);
    for (final changedProduct in [
      product(id: '2'),
      product(name: 'Lotion'),
      product(price: 200),
      product(categoryId: 'body'),
      product(stock: 0),
      product(thumbnailPath: 'assets/lotion.webp'),
      product(createdAt: DateTime.utc(2025)),
    ]) {
      expect(state.copyWith(products: [changedProduct]), isNot(state));
    }
    expect(
      CatalogState(
        products: [
          product(id: 'a'),
          product(id: 'b'),
        ],
      ),
      isNot(
        CatalogState(
          products: [
            product(id: 'b'),
            product(id: 'a'),
          ],
        ),
      ),
    );
  });

  test('status types and typed failure messages participate in equality', () {
    final catalogStatuses = <CatalogStatus>[
      const CatalogInitial(),
      const CatalogLoading(),
      const CatalogSuccess(),
      const CatalogEmpty(),
      const CatalogFailure(AppMessageCode.catalogLoadFailed),
    ];
    expect(catalogStatuses.toSet(), hasLength(5));
    expect(
      const CatalogFailure(AppMessageCode.catalogLoadFailed),
      CatalogFailure(AppMessageCode.catalogLoadFailed),
    );
    expect(
      const CatalogFailure(AppMessageCode.catalogLoadFailed),
      isNot(const CatalogFailure(AppMessageCode.catalogLoadMoreFailed)),
    );
    expect(
      const PaginationFailure(AppMessageCode.catalogLoadFailed),
      PaginationFailure(AppMessageCode.catalogLoadFailed),
    );
    expect(
      const PaginationFailure(AppMessageCode.catalogLoadFailed),
      isNot(const PaginationFailure(AppMessageCode.catalogLoadMoreFailed)),
    );
    expect(<PaginationStatus>{
      const PaginationIdle(),
      const PaginationLoading(),
      const PaginationFailure(AppMessageCode.catalogLoadFailed),
    }, hasLength(3));
    expect(
      CatalogState(
        status: const CatalogFailure(AppMessageCode.catalogLoadFailed),
      ),
      isNot(
        CatalogState(
          status: const CatalogFailure(AppMessageCode.catalogLoadMoreFailed),
        ),
      ),
    );
    expect(
      CatalogState(
        paginationStatus: const PaginationFailure(
          AppMessageCode.catalogLoadFailed,
        ),
      ),
      isNot(
        CatalogState(
          paginationStatus: const PaginationFailure(
            AppMessageCode.catalogLoadMoreFailed,
          ),
        ),
      ),
    );
  });

  test(
    'constructor and copyWith defensively copy and freeze product lists',
    () {
      final original = [product()];
      final state = CatalogState(products: original);
      original.clear();
      expect(state.products, hasLength(1));
      expect(() => state.products.clear(), throwsUnsupportedError);

      final replacements = [product(id: '2')];
      final copy = state.copyWith(products: replacements);
      replacements.clear();
      expect(copy.products.single.id, '2');
      expect(() => copy.products[0] = product(), throwsUnsupportedError);
      expect(state.products.single.id, '1');
    },
  );

  test(
    'copyWith preserves omitted fields and supports false and empty values',
    () {
      final state = CatalogState(
        status: const CatalogSuccess(),
        paginationStatus: const PaginationFailure(
          AppMessageCode.catalogLoadFailed,
        ),
        products: [product()],
        query: const ProductQuery(search: 'cream', page: 2),
        hasMore: true,
      );

      final copy = state.copyWith(hasMore: false, products: []);

      expect(copy.hasMore, isFalse);
      expect(copy.products, isEmpty);
      expect(copy.status, state.status);
      expect(copy.paginationStatus, state.paginationStatus);
      expect(copy.query, state.query);
      expect(state.hasMore, isTrue);
    },
  );

  test('copyWith clears failures by replacing typed status payloads', () {
    final state = CatalogState(
      status: const CatalogFailure(AppMessageCode.catalogLoadFailed),
      paginationStatus: const PaginationFailure(
        AppMessageCode.catalogLoadMoreFailed,
      ),
    );

    final copy = state.copyWith(
      status: const CatalogSuccess(),
      paginationStatus: const PaginationIdle(),
    );

    expect(copy.status, const CatalogSuccess());
    expect(copy.paginationStatus, const PaginationIdle());
  });

  test(
    'copyWith can replace a query with independently cleared nullable filters',
    () {
      final state = CatalogState(
        query: const ProductQuery(
          search: 'cream',
          categoryId: 'skin',
          minPrice: 100,
          maxPrice: 200,
        ),
      );

      final copy = state.copyWith(
        query: state.query.copyWith(
          clearSearch: true,
          clearCategoryId: true,
          clearMinPrice: true,
          clearMaxPrice: true,
        ),
      );

      expect(copy.query, const ProductQuery());
      expect(copy, isNot(state));
      expect(state.query.search, 'cream');
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';

void main() {
  group('ProductQuery', () {
    const query = ProductQuery(
      search: 'phone',
      categoryId: 'electronics',
      minPrice: 100,
      maxPrice: 500,
      sort: ProductSort.priceAscending,
      page: 3,
    );

    test('uses the expected default values', () {
      const result = ProductQuery();

      expect(result.page, 1);
      expect(result.sort, ProductSort.newestFirst);
      expect(ProductQuery.pageSize, 20);
      expect(result.search, isNull);
      expect(result.categoryId, isNull);
      expect(result.minPrice, isNull);
      expect(result.maxPrice, isNull);
    });

    test('copyWith updates one field and preserves all others', () {
      final result = query.copyWith(search: 'tablet');

      expect(result.search, 'tablet');
      expect(result.categoryId, query.categoryId);
      expect(result.minPrice, query.minPrice);
      expect(result.maxPrice, query.maxPrice);
      expect(result.sort, query.sort);
      expect(result.page, query.page);
      expect(query.search, 'phone');
    });

    test('copyWith without arguments preserves all fields', () {
      final result = query.copyWith();

      expect(result.search, query.search);
      expect(result.categoryId, query.categoryId);
      expect(result.minPrice, query.minPrice);
      expect(result.maxPrice, query.maxPrice);
      expect(result.sort, query.sort);
      expect(result.page, query.page);
    });

    test('clearSearch removes only the search filter', () {
      final result = query.copyWith(clearSearch: true);

      expect(result.search, isNull);
      expect(result.categoryId, query.categoryId);
      expect(result.minPrice, query.minPrice);
      expect(result.maxPrice, query.maxPrice);
      expect(result.sort, query.sort);
      expect(result.page, query.page);
    });

    test('clearCategoryId removes only the category filter', () {
      final result = query.copyWith(clearCategoryId: true);

      expect(result.search, query.search);
      expect(result.categoryId, isNull);
      expect(result.minPrice, query.minPrice);
      expect(result.maxPrice, query.maxPrice);
      expect(result.sort, query.sort);
      expect(result.page, query.page);
    });

    test('clearMinPrice removes only the minimum price filter', () {
      final result = query.copyWith(clearMinPrice: true);

      expect(result.search, query.search);
      expect(result.categoryId, query.categoryId);
      expect(result.minPrice, isNull);
      expect(result.maxPrice, query.maxPrice);
      expect(result.sort, query.sort);
      expect(result.page, query.page);
    });

    test('clearMaxPrice removes only the maximum price filter', () {
      final result = query.copyWith(clearMaxPrice: true);

      expect(result.search, query.search);
      expect(result.categoryId, query.categoryId);
      expect(result.minPrice, query.minPrice);
      expect(result.maxPrice, isNull);
      expect(result.sort, query.sort);
      expect(result.page, query.page);
    });

    test('clear flags take precedence over replacement values', () {
      final result = query.copyWith(
        search: 'tablet',
        categoryId: 'accessories',
        minPrice: 200,
        maxPrice: 400,
        clearSearch: true,
        clearCategoryId: true,
        clearMinPrice: true,
        clearMaxPrice: true,
      );

      expect(result.search, isNull);
      expect(result.categoryId, isNull);
      expect(result.minPrice, isNull);
      expect(result.maxPrice, isNull);
      expect(result.sort, query.sort);
      expect(result.page, query.page);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';

void main() {
  group('MockProductRepository', () {
    final products = [
      Product(
        id: 'c',
        name: 'Daily Cream',
        price: 200,
        categoryId: 'skincare',
        stock: 1,
        thumbnailPath: 'assets/cream.webp',
        createdAt: DateTime.utc(2026, 1, 3),
      ),
      Product(
        id: 'a',
        name: 'Night CREAM',
        price: 200,
        categoryId: 'skincare',
        stock: 0,
        thumbnailPath: 'assets/cream.webp',
        createdAt: DateTime.utc(2026, 1, 3),
      ),
      Product(
        id: 'e',
        name: 'Light cream',
        price: 100,
        categoryId: 'skincare',
        stock: 2,
        thumbnailPath: 'assets/cream.webp',
        createdAt: DateTime.utc(2026, 1, 1),
      ),
      Product(
        id: 'b',
        name: 'Body Cream',
        price: 200,
        categoryId: 'body-care',
        stock: 3,
        thumbnailPath: 'assets/cream.webp',
        createdAt: DateTime.utc(2026, 1, 2),
      ),
      Product(
        id: 'd',
        name: 'Face Lotion',
        price: 300,
        categoryId: 'skincare',
        stock: 4,
        thumbnailPath: 'assets/lotion.webp',
        createdAt: DateTime.utc(2026, 1, 2),
      ),
      Product(
        id: 'f',
        name: 'Rich Cream',
        price: 400,
        categoryId: 'skincare',
        stock: 5,
        thumbnailPath: 'assets/cream.webp',
        createdAt: DateTime.utc(2026, 1, 4),
      ),
    ];
    late MockProductRepository repository;

    setUp(() {
      repository = MockProductRepository(products: products);
    });

    test(
      'search trims whitespace and matches Latin names ignoring case',
      () async {
        final page = await repository.getProducts(
          const ProductQuery(search: '  cReAm \t'),
        );

        expect(page.items.map((p) => p.id), ['f', 'a', 'c', 'b', 'e']);
        expect(page.hasMore, isFalse);
      },
    );

    test('filters by category', () async {
      final page = await repository.getProducts(
        const ProductQuery(categoryId: 'body-care'),
      );

      expect(page.items.map((p) => p.id), ['b']);
      expect(page.hasMore, isFalse);
    });

    test('minimum price is inclusive without requiring a maximum', () async {
      final page = await repository.getProducts(
        const ProductQuery(minPrice: 200),
      );

      expect(page.items.map((p) => p.id), ['f', 'a', 'c', 'b', 'd']);
    });

    test('maximum price is inclusive without requiring a minimum', () async {
      final page = await repository.getProducts(
        const ProductQuery(maxPrice: 200),
      );

      expect(page.items.map((p) => p.id), ['a', 'c', 'b', 'e']);
    });

    test('combines search, category, and both price limits', () async {
      final page = await repository.getProducts(
        const ProductQuery(
          search: 'cream',
          categoryId: 'skincare',
          minPrice: 200,
          maxPrice: 300,
        ),
      );

      expect(page.items.map((p) => p.id), ['a', 'c']);
      expect(page.hasMore, isFalse);
    });

    const sortedIds = {
      ProductSort.priceAscending: ['e', 'a', 'b', 'c', 'd', 'f'],
      ProductSort.priceDescending: ['f', 'd', 'a', 'b', 'c', 'e'],
      ProductSort.newestFirst: ['f', 'a', 'c', 'b', 'd', 'e'],
      ProductSort.oldestFirst: ['e', 'b', 'd', 'a', 'c', 'f'],
    };

    for (final sort in ProductSort.values) {
      test(
        '$sort orders primary values and breaks ties by ID ascending',
        () async {
          final page = await repository.getProducts(ProductQuery(sort: sort));

          expect(page.items.map((p) => p.id), sortedIds[sort]);
        },
      );
    }

    test('returns an empty page when no products match', () async {
      final page = await repository.getProducts(
        const ProductQuery(search: 'missing'),
      );

      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
    });

    for (final page in [0, -1]) {
      test('rejects page $page with ArgumentError', () async {
        await expectLater(
          repository.getProducts(ProductQuery(page: page)),
          throwsArgumentError,
        );
      });
    }

    test(
      'changes to the injected list do not change repository results',
      () async {
        final mutableProducts = List<Product>.of(products);
        final isolatedRepository = MockProductRepository(
          products: mutableProducts,
        );
        final before = await isolatedRepository.getProducts(
          const ProductQuery(),
        );

        mutableProducts.clear();
        final after = await isolatedRepository.getProducts(
          const ProductQuery(),
        );

        expect(before.items, hasLength(6));
        expect(after.items, orderedEquals(before.items));
        expect(after.hasMore, before.hasMore);
      },
    );
  });

  group('MockProductRepository pagination', () {
    late List<Product> products;
    late MockProductRepository repository;
    const query = ProductQuery(sort: ProductSort.priceAscending);

    setUp(() {
      products = List.generate(
        45,
        (i) => Product(
          id: 'p${i.toString().padLeft(2, '0')}',
          name: 'Demo Cream $i',
          price: (45 - i) * 100,
          categoryId: i < 22 ? 'body-care' : 'skincare',
          stock: 1,
          thumbnailPath: 'assets/cream.webp',
          createdAt: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
        ),
      );
      repository = MockProductRepository(products: products);
    });

    test('sorts before pagination and returns 20, 20, then 5 items', () async {
      final first = await repository.getProducts(query);
      final second = await repository.getProducts(query.copyWith(page: 2));
      final third = await repository.getProducts(query.copyWith(page: 3));

      final expected = products.reversed.toList();
      expect(first.items, orderedEquals(expected.sublist(0, 20)));
      expect(second.items, orderedEquals(expected.sublist(20, 40)));
      expect(third.items, orderedEquals(expected.sublist(40)));
      expect(first.hasMore, isTrue);
      expect(second.hasMore, isTrue);
      expect(third.hasMore, isFalse);
    });

    test('hasMore is false on a full final page', () async {
      final fullPageRepository = MockProductRepository(
        products: products.take(40).toList(),
      );

      final first = await fullPageRepository.getProducts(query);
      final last = await fullPageRepository.getProducts(
        query.copyWith(page: 2),
      );

      expect(first.items, hasLength(20));
      expect(first.hasMore, isTrue);
      expect(last.items, hasLength(20));
      expect(last.hasMore, isFalse);
    });

    test(
      'filters before pagination and derives hasMore from matching count',
      () async {
        final filteredQuery = query.copyWith(categoryId: 'skincare');

        final first = await repository.getProducts(filteredQuery);
        final last = await repository.getProducts(
          filteredQuery.copyWith(page: 2),
        );

        final expected = products.sublist(22).reversed.toList();
        expect(first.items, orderedEquals(expected.sublist(0, 20)));
        expect(last.items, orderedEquals(expected.sublist(20)));
        expect(first.hasMore, isTrue);
        expect(last.hasMore, isFalse);
      },
    );

    test('returns an empty page beyond the final page', () async {
      final page = await repository.getProducts(query.copyWith(page: 4));

      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
    });
  });
}

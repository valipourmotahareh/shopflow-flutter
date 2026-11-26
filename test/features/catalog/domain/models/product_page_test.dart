import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';

void main() {
  group('ProductPage', () {
    final product = Product(
      id: 'product-1',
      name: 'Phone',
      price: 100,
      categoryId: 'electronics',
      stock: 1,
      thumbnailPath: 'assets/products/phone.jpg',
      createdAt: DateTime.utc(2026, 1, 1),
    );

    for (final hasMore in [true, false]) {
      test('preserves supplied items and hasMore = $hasMore', () {
        final items = [product];

        final page = ProductPage(items: items, hasMore: hasMore);

        expect(page.items, orderedEquals(items));
        expect(page.hasMore, hasMore);
      });
    }

    test('changes to the original list do not affect items', () {
      final items = [product];
      final page = ProductPage(items: items, hasMore: false);

      items.clear();

      expect(items, isEmpty);
      expect(page.items, orderedEquals([product]));
    });

    test('items reject additions, replacements, and removals', () {
      final page = ProductPage(items: [product], hasMore: false);

      expect(() => page.items.add(product), throwsUnsupportedError);
      expect(() => page.items[0] = product, throwsUnsupportedError);
      expect(() => page.items.removeAt(0), throwsUnsupportedError);
      expect(page.items, orderedEquals([product]));
    });
  });
}

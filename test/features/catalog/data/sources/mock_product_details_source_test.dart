import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/data/sources/mock_product_details_source.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_details.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';

final class LookupOnlyRepository implements ProductRepository {
  LookupOnlyRepository(List<Product> products)
    : delegate = MockProductRepository(products: products);

  final MockProductRepository delegate;
  final lookups = <String>[];

  @override
  Future<Product?> getProductById(String id) {
    lookups.add(id);
    return delegate.getProductById(id);
  }

  @override
  Future<ProductPage> getProducts(ProductQuery query) =>
      throw StateError('Details must not query catalog pages');
}

Product product(String id, {String categoryId = 'skincare'}) => Product(
  id: id,
  name: 'کرم نمایشی $id',
  price: 1234567,
  categoryId: categoryId,
  stock: 3,
  thumbnailPath: 'assets/$id.webp',
  createdAt: DateTime.utc(2026),
);

void main() {
  test(
    'lookup maps the existing product without replacing or querying the catalog',
    () async {
      final original = product('cream');
      final repository = LookupOnlyRepository([original]);
      final source = MockProductDetailsSource(productRepository: repository);

      final details = await source.getDetails(original.id);

      expect(details, isNotNull);
      if (details == null) return;
      expect(details.product, same(original));
      expect(details.categoryName, 'مراقبت پوست');
      expect(details.description, contains(original.name));
      expect(details.description, contains('نمایشی'));
      expect(details.specifications['شناسهٔ محصول'], original.id);
      expect(details.specifications['موجودی فعلی'], '3');
      expect(details.images.first.assetPath, original.thumbnailPath);
      expect(repository.lookups, ['cream']);
    },
  );

  test('missing products return null after a single ID lookup', () async {
    final repository = LookupOnlyRepository([]);
    final result = await MockProductDetailsSource(
      productRepository: repository,
    ).getDetails('missing');

    expect(result, isNull);
    expect(repository.lookups, ['missing']);
  });

  test(
    'reference counts include both 100 and 300 boundaries with stable ordering',
    () async {
      final repository = LookupOnlyRepository([
        product('É'),
        product('È'),
        product('cream'),
      ]);
      final source = MockProductDetailsSource(productRepository: repository);

      for (final entry in {'É': 100, 'È': 300, 'cream': null}.entries) {
        final first = await source.getDetails(entry.key);
        final second = await MockProductDetailsSource(
          productRepository: repository,
        ).getDetails(entry.key);
        expect(first, isNotNull);
        if (first == null) continue;
        expect(first.images.length, inInclusiveRange(100, 300));
        if (entry.value != null) expect(first.images, hasLength(entry.value));
        expect(
          first.images.map((image) => image.id).toSet(),
          hasLength(first.images.length),
        );
        expect(first.images.first.id, '${entry.key}-image-1');
        expect(first.images[1].id, '${entry.key}-image-2');
        expect(
          first.images.last.id,
          '${entry.key}-image-${first.images.length}',
        );
        expect(
          first.images.every(
            (image) =>
                image.assetPath.startsWith('assets/') && image.label.isNotEmpty,
          ),
          isTrue,
        );
        expect(
          first.images.map((image) => image.assetPath).toSet().length,
          lessThanOrEqualTo(4),
        );
        expect(second, first);
        expect(second.hashCode, first.hashCode);
      }
    },
  );

  test(
    'every supported category has deterministic readable mock specifications',
    () async {
      const categories = [
        'skincare',
        'sunscreen',
        'face-makeup',
        'eye-makeup',
        'lip-makeup',
        'haircare',
        'body-care',
        'fragrance',
      ];
      final repository = LookupOnlyRepository([
        for (final category in categories)
          product(category, categoryId: category),
      ]);
      final source = MockProductDetailsSource(productRepository: repository);

      for (final category in categories) {
        final details = await source.getDetails(category);
        expect(details, isNotNull);
        if (details == null) continue;
        expect(details.categoryName, isNot(category));
        expect(details.specifications, isNotEmpty);
        expect(details.images.length, inInclusiveRange(100, 300));
      }
    },
  );

  test(
    'details defensively copy collections and compare reference metadata by value',
    () {
      const image = ProductImageReference(
        id: '1',
        assetPath: 'assets/1.webp',
        label: 'تصویر اول',
      );
      final images = [image];
      final specifications = {'نوع': 'نمایشی'};
      final details = ProductDetails(
        product: product('cream'),
        description: 'شرح',
        categoryName: 'پوست',
        specifications: specifications,
        images: images,
      );
      images.clear();
      specifications.clear();

      expect(details.images, [image]);
      expect(details.specifications, {'نوع': 'نمایشی'});
      expect(() => details.images.clear(), throwsUnsupportedError);
      expect(() => details.specifications.clear(), throwsUnsupportedError);
      expect(
        image,
        ProductImageReference(
          id: '1',
          assetPath: 'assets/1.webp',
          label: 'تصویر اول',
        ),
      );
      expect(
        details,
        ProductDetails(
          product: product('cream'),
          description: 'شرح',
          categoryName: 'پوست',
          specifications: {'نوع': 'نمایشی'},
          images: [image],
        ),
      );
    },
  );
}

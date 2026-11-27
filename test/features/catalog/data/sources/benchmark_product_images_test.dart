import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/data/sources/beauty_product_seeds.dart';
import 'package:shopflow/features/catalog/data/sources/benchmark_product_images.dart';
import 'package:shopflow/features/catalog/data/sources/mock_product_details_source.dart';
import 'package:shopflow/features/catalog/data/sources/mock_product_generator.dart';
import 'package:shopflow/features/catalog/data/sources/product_image_pool.dart';
import 'package:shopflow/features/catalog/data/sources/real_product_images.dart';

void main() {
  test(
    'benchmarks replace three existing synthetic entries, not real products or IDs',
    () async {
      final products = generateMockProducts();
      final repository = MockProductRepository(products: products);
      final source = MockProductDetailsSource(productRepository: repository);
      expect(products.length, 10020);
      expect(products.map((product) => product.id).toSet().length, 10020);
      expect(products.take(beautyProductSeeds.length), beautyProductSeeds);
      expect(benchmarkGalleryCounts.values.toList(), [100, 200, 300]);
      expect(
        products.skip(10017).map((product) => product.id),
        benchmarkGalleryCounts.keys,
      );
      final available = {
        for (final paths in realProductImagePaths.values) ...paths,
      };
      for (final entry in benchmarkGalleryCounts.entries) {
        final details = await source.getDetails(entry.key);
        expect(details, isNotNull);
        if (details == null) continue;
        final paths = details.images.map((image) => image.assetPath).toList();
        expect(paths.length, entry.value);
        expect(paths.toSet().length, entry.value);
        expect(available.containsAll(paths), isTrue);
        expect(paths.first, details.product.thumbnailPath);
        expect(details.product.name, benchmarkProductNames[entry.key]);
        expect(details.description, contains('گالری یک کالای برنددار نیستند'));
        expect(details.specifications['تعداد تصاویر متمایز'], '${entry.value}');
        expect(await source.getDetails(entry.key), details);
        expect(
          () => benchmarkGalleryPaths[entry.key]?.clear(),
          throwsUnsupportedError,
        );
      }
      // Real product gallery order and cardinality stay exactly as curated.
      for (final seed in beautyProductSeeds) {
        expect(
          productGalleryPaths(seed.id, seed.categoryId),
          realProductImagePaths[seed.id],
        );
        expect(
          productGalleryPaths(seed.id, seed.categoryId).length,
          inInclusiveRange(2, 9),
        );
      }
    },
  );
}

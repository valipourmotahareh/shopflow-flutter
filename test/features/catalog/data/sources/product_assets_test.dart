import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/data/sources/beauty_product_seeds.dart';
import 'package:shopflow/features/catalog/data/sources/benchmark_product_images.dart';
import 'package:shopflow/features/catalog/data/sources/demo_product_information.dart';
import 'package:shopflow/features/catalog/data/sources/mock_product_details_source.dart';
import 'package:shopflow/features/catalog/data/sources/mock_product_generator.dart';
import 'package:shopflow/features/catalog/data/sources/product_image_pool.dart';
import 'package:shopflow/features/catalog/data/sources/real_product_images.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_category.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final paths = {for (final images in realProductImagePaths.values) ...images};

  test(
    'every real WebP is bundled, valid, unique and accounted for by owner authorization',
    () async {
      final source =
          jsonDecode(
                File('tool/product_image_manifest.json').readAsStringSync(),
              )
              as Map<String, Object?>;
      final files = (source['files'] as List<Object?>)
          .cast<Map<String, Object?>>();
      final registered = (await AssetManifest.loadFromAssetBundle(
        rootBundle,
      )).listAssets().toSet();
      expect(source['authorization_kind'], 'owner-provided');
      expect(source['independently_verified_public_license'], isFalse);
      expect(files.length, paths.length);
      expect(source['image_file_count'], paths.length);
      final encodedImages = <String>{};
      var totalBytes = 0;
      for (final image in files) {
        final path = image['asset_path'] as String;
        expect(paths, contains(path));
        expect(File(path).existsSync(), isTrue, reason: path);
        expect(registered, contains(path), reason: path);
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF');
        expect(ascii.decode(bytes.sublist(8, 12)), 'WEBP');
        expect(bytes.length, image['bytes']);
        encodedImages.add(base64Encode(bytes));
        totalBytes += bytes.length;
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, image['width']);
        expect(frame.image.height, image['height']);
        expect(frame.image.width, inInclusiveRange(128, 1600));
        expect(frame.image.height, inInclusiveRange(128, 1600));
        frame.image.dispose();
        codec.dispose();
      }
      expect(
        encodedImages.length,
        paths.length,
        reason: 'Identical files must not be copied under multiple names',
      );
      expect(totalBytes, source['total_asset_bytes']);
      final actual = Directory('assets/images/products')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.webp'))
          .map((file) => file.path)
          .toSet();
      expect(
        actual,
        paths,
        reason: 'Remove obsolete AI and unreferenced image files',
      );
    },
  );

  test(
    'all 10020 products resolve locally; every seed matches its own source and synthetic donors stay relevant',
    () async {
      final products = generateMockProducts();
      final source = MockProductDetailsSource(
        productRepository: MockProductRepository(products: products),
      );
      final provenance =
          jsonDecode(
                File('tool/product_image_manifest.json').readAsStringSync(),
              )
              as Map<String, Object?>;
      final rows = (provenance['products'] as List<Object?>)
          .cast<Map<String, Object?>>();
      final byId = {for (final row in rows) row['product_id']: row};
      expect(products.length, 10020);
      expect(
        products.map((product) => product.id).toSet().length,
        products.length,
      );
      expect(
        realProductImagePaths.keys.toSet(),
        beautyProductSeeds.map((product) => product.id).toSet(),
      );
      expect(
        realCategoryDonorIds.keys.toSet(),
        catalogCategoryLabels.keys.toSet(),
      );
      for (var index = 0; index < beautyProductSeeds.length; index++) {
        expect(products[index], same(beautyProductSeeds[index]));
      }
      for (final product in products) {
        final donor = productImageDonorId(
          product.id,
          product.categoryId,
          productName: product.name,
        );
        final benchmark = benchmarkGalleryPaths[product.id];
        if (benchmark == null) {
          expect(realCategoryDonorIds[product.categoryId], contains(donor));
        }
        final expected = benchmark ?? realProductImagePaths[donor];
        expect(expected, isNotNull);
        expect(product.thumbnailPath, expected?.first);
        expect(paths, contains(product.thumbnailPath));
        final details = await source.getDetails(product.id);
        expect(details, isNotNull);
        if (details == null) continue;
        expect(details.product, same(product));
        expect(
          details.images.map((image) => image.assetPath).toList(),
          expected,
        );
        expect(
          details.images.map((image) => image.assetPath).toSet().length,
          details.images.length,
          reason: 'Do not inflate galleries by repeating references',
        );
        expect(details.description, contains(product.name));
        if (hasExactProductPhotos(product.id)) {
          final row = byId[product.id];
          expect(row?['seed_name'], product.name);
          expect(row?['category_id'], product.categoryId);
          expect(
            row?['product_url'],
            'https://liateam.ir/products/${row?['source_product_id']}',
          );
          final sources = provenance['sources'] as Map<String, Object?>;
          final authorizations =
              provenance['authorizations'] as Map<String, Object?>;
          for (final url in row?['source_urls'] as List<Object?>) {
            final image = sources[url] as Map<String, Object?>;
            final authorization =
                authorizations[image['authorization_id']]
                    as Map<String, Object?>;
            expect(authorization['authorization_kind'], 'owner-provided');
            expect(
              authorization['license'],
              'LicenseRef-LiateamOwnerProvidedAssignmentAuthorization',
            );
            expect(
              url,
              startsWith('https://s3.liateam.ir/lamia/public/product_group/'),
            );
            expect(authorization['attribution'], isNotEmpty);
            expect(image['source_sha256'], isNotEmpty);
          }
        } else {
          expect(details.specifications['نوع تصویر'], contains('مشترک'));
        }
      }
      expect(await source.getDetails('missing-id'), isNull);
      expect(paths, contains(productImagePath('unknown-category', 0)));
    },
  );

  test(
    'synthetic photo selection prefers the same product type when it is available',
    () {
      for (final product in generateMockProducts().where(
        (p) =>
            p.id.startsWith('synthetic-beauty-') &&
            p.name.startsWith('شامپو بدن'),
      )) {
        final donor = productImageDonorId(
          product.id,
          product.categoryId,
          productName: product.name,
        );
        expect(realImageDonorNames[donor], contains('شامپو بدن'));
        expect(
          productGalleryPaths(
            product.id,
            product.categoryId,
            productName: product.name,
          ),
          realProductImagePaths[donor],
        );
      }
      final foundation = generateMockProducts().firstWhere(
        (p) =>
            p.id.startsWith('synthetic-beauty-') &&
            p.categoryId == 'face-makeup',
      );
      final donor = productImageDonorId(
        foundation.id,
        foundation.categoryId,
        productName: foundation.name,
      );
      expect(realImageDonorNames[donor], contains('کرم'));
      expect(realImageDonorNames[donor], isNot(contains('کانسیلر')));
    },
  );

  test(
    'demo specifications preserve explicit sizes and avoid invented manufacturer claims',
    () {
      Product product(String name, String category) => Product(
        id: category,
        name: name,
        categoryId: category,
        price: 100,
        stock: 1,
        thumbnailPath: productThumbnailPath(category, category),
        createdAt: DateTime.utc(2026),
      );
      final fragrance = demoProductInformation(
        product('تریپ فیوم TRUST aura ۷٫۵ میل', 'fragrance'),
      );
      expect(
        fragrance.specifications['حجم'],
        '۷٫۵ میلی‌لیتر (طبق نام کاتالوگ)',
      );
      expect(fragrance.specifications['نوع محصول'], 'تریپ فیوم');
      final soap = demoProductInformation(
        product('پن آبرسان ۱۰۰ گرم', 'skincare'),
      );
      expect(soap.specifications['وزن'], '۱۰۰ گرم (طبق نام کاتالوگ)');
      final set = demoProductInformation(
        product('مسواک نرم ۳ عدد', 'oral-care'),
      );
      expect(set.specifications['تعداد در بسته'], '۳ عدد (طبق نام کاتالوگ)');
      final hair = demoProductInformation(
        product('شامپو تراست ۲۵۰ میلی‌لیتر', 'haircare'),
      );
      expect(hair.specifications['حجم'], '۲۵۰ میلی‌لیتر (طبق نام کاتالوگ)');
      final unknown = demoProductInformation(
        product('محصول بدون اندازه', 'skincare'),
      );
      expect(
        unknown.specifications['حجم / وزن'],
        'در نام کاتالوگ ذکر نشده است',
      );
      expect(unknown.specifications.containsKey('حجم'), isFalse);
      for (final category in catalogCategoryLabels.keys) {
        final information = demoProductInformation(
          product('محصول نمایشی', category),
        );
        expect(
          information.specifications['دسته‌بندی'],
          productCategoryLabel(category),
        );
        expect(information.specifications.containsKey('ترکیبات'), isFalse);
        expect(information.specifications.containsKey('ماندگاری'), isFalse);
        expect(information.description, contains('مشترک'));
      }
    },
  );
}

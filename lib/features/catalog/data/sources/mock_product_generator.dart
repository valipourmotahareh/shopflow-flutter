import '../../domain/entities/product.dart';
import 'beauty_product_seeds.dart';
import 'benchmark_product_images.dart';
import 'product_image_pool.dart';

/// Returns curated seeds first, followed by explicitly synthetic demo products.
/// Prices are fictional integer IRR amounts. Synthetic products share relevant real product photographs.
List<Product> generateMockProducts({int totalCount = 10020}) {
  if (totalCount < 0) {
    throw RangeError.range(totalCount, 0, null, 'totalCount');
  }

  final products = beautyProductSeeds.take(totalCount).toList();
  final firstCreatedAt = DateTime.utc(2025, 1, 1);

  for (var index = 0; products.length < totalCount; index++) {
    final category = _categories[index % _categories.length];
    final variant = index ~/ _categories.length;
    final type = category.types[variant % category.types.length];
    final detail = category
        .details[(variant ~/ category.types.length) % category.details.length];
    final size =
        category.sizes[(variant ~/
                (category.types.length * category.details.length)) %
            category.sizes.length];

    final id = 'synthetic-beauty-${(index + 1).toString().padLeft(6, '0')}';
    final name =
        benchmarkProductNames[id] ??
        '$type $detail، $size — نمونهٔ نمایشی ${index + 1}';
    products.add(
      Product(
        // This namespace is separate from the curated real-product seed IDs.
        id: id,
        name: name,
        price: category.basePrice + ((index * 37) % 200) * 50000,
        categoryId: category.id,
        stock: (index * 17) % 61,
        thumbnailPath: productThumbnailPath(id, category.id, productName: name),
        createdAt: firstCreatedAt.add(Duration(minutes: index)),
      ),
    );
  }

  return List<Product>.unmodifiable(products);
}

const _categories = [
  (
    id: 'skincare',
    types: ['کرم مرطوب‌کننده', 'ژل شست‌وشوی صورت', 'ماسک آبرسان صورت'],
    details: ['مخصوص پوست خشک', 'مخصوص پوست چرب', 'مخصوص پوست مختلط'],
    sizes: ['۳۰ میلی‌لیتر', '۵۰ میلی‌لیتر', '۱۰۰ میلی‌لیتر'],
    basePrice: 2500000,
  ),
  (
    id: 'sunscreen',
    types: ['ضدآفتاب کرمی', 'ضدآفتاب فلوئیدی', 'ضدآفتاب ژلی'],
    details: ['بی‌رنگ SPF 30', 'بی‌رنگ SPF 50', 'بژ روشن SPF 50'],
    sizes: ['۳۰ میلی‌لیتر', '۵۰ میلی‌لیتر', '۷۵ میلی‌لیتر'],
    basePrice: 4000000,
  ),
  (
    id: 'face-makeup',
    types: ['کرم‌پودر مات', 'کرم‌پودر سبک', 'کرم‌پودر ساتنی'],
    details: ['رنگ بژ روشن', 'رنگ بژ طبیعی', 'رنگ بژ تیره'],
    sizes: ['۲۰ میلی‌لیتر', '۳۰ میلی‌لیتر', '۴۰ میلی‌لیتر'],
    basePrice: 3500000,
  ),
  (
    id: 'eye-makeup',
    types: ['مداد چشم نرم', 'مداد چشم مات', 'مداد چشم متالیک'],
    details: ['رنگ مشکی', 'رنگ قهوه‌ای', 'رنگ سرمه‌ای'],
    sizes: ['۱ گرم', '۱٫۲ گرم', '۱٫۵ گرم'],
    basePrice: 1500000,
  ),
  (
    id: 'lip-makeup',
    types: ['رژ لب مایع مات', 'رژ لب مایع براق', 'تینت لب'],
    details: ['رنگ رز', 'رنگ آجری', 'رنگ آلبالویی'],
    sizes: ['۳ میلی‌لیتر', '۴ میلی‌لیتر', '۵ میلی‌لیتر'],
    basePrice: 2000000,
  ),
  (
    id: 'haircare',
    types: ['شامپو', 'نرم‌کنندهٔ مو', 'ماسک مو'],
    details: ['مخصوص موی خشک', 'مخصوص موی رنگ‌شده', 'مخصوص موی فر'],
    sizes: ['۱۵۰ میلی‌لیتر', '۲۵۰ میلی‌لیتر', '۴۰۰ میلی‌لیتر'],
    basePrice: 3000000,
  ),
  (
    id: 'body-care',
    types: ['لوسیون بدن', 'کرم بدن', 'شامپو بدن'],
    details: ['با رایحهٔ وانیل', 'با رایحهٔ گل رز', 'بدون رایحه'],
    sizes: ['۲۰۰ میلی‌لیتر', '۳۰۰ میلی‌لیتر', '۵۰۰ میلی‌لیتر'],
    basePrice: 1800000,
  ),
  (
    id: 'fragrance',
    types: ['ادو تویلت', 'ادو پرفیوم', 'بادی میست'],
    details: ['با رایحهٔ گلی', 'با رایحهٔ چوبی', 'با رایحهٔ مرکباتی'],
    sizes: ['۳۰ میلی‌لیتر', '۵۰ میلی‌لیتر', '۱۰۰ میلی‌لیتر'],
    basePrice: 6000000,
  ),
];

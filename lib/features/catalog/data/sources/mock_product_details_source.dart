import '../../domain/models/product_details.dart';
import '../../domain/repositories/product_repository.dart';

final class MockProductDetailsSource {
  const MockProductDetailsSource({required ProductRepository productRepository})
    : _productRepository = productRepository;

  final ProductRepository _productRepository;

  Future<ProductDetails?> getDetails(String productId) async {
    final product = await _productRepository.getProductById(productId);
    if (product == null) return null;

    final categoryName = switch (product.categoryId) {
      'skincare' => 'مراقبت پوست',
      'sunscreen' => 'ضدآفتاب',
      'face-makeup' => 'آرایش صورت',
      'eye-makeup' => 'آرایش چشم',
      'lip-makeup' => 'آرایش لب',
      'haircare' => 'مراقبت مو',
      'body-care' => 'مراقبت بدن',
      'fragrance' => 'عطر',
      _ => product.categoryId,
    };
    // A bounded, platform-independent hash; String.hashCode is not a seed.
    final imageCount =
        100 +
        product.id.codeUnits.fold<int>(
          0,
          (value, codeUnit) => (value * 31 + codeUnit) % 201,
        );

    return ProductDetails(
      product: product,
      categoryName: categoryName,
      description:
          '${product.name} از دستهٔ $categoryName در کاتالوگ ShopFlow است. '
          'توضیحات، مشخصات و تصاویر این صفحه برای نسخهٔ نمایشی تهیه شده‌اند.',
      specifications: {
        'شناسهٔ محصول': product.id,
        'دسته‌بندی': categoryName,
        'موجودی فعلی': '${product.stock}',
        'نوع اطلاعات': 'نمونهٔ نمایشی',
      },
      images: List.generate(
        imageCount,
        (index) => ProductImageReference(
          id: '${product.id}-image-${index + 1}',
          // Reuse a small local asset pool. These are reserved references, not
          // supplied assets or hundreds of distinct product photographs.
          assetPath: index % 4 == 0
              ? product.thumbnailPath
              : 'assets/images/products/${product.categoryId}-detail-${index % 4}.webp',
          label: '${product.name}، تصویر ${index + 1}',
        ),
      ),
    );
  }
}

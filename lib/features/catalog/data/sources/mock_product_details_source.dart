import '../../domain/models/product_details.dart';
import '../../domain/models/product_category.dart';
import '../../domain/repositories/product_repository.dart';
import 'demo_product_information.dart';
import 'product_image_pool.dart';
import 'benchmark_product_images.dart';

final class MockProductDetailsSource {
  const MockProductDetailsSource({required ProductRepository productRepository})
    : _productRepository = productRepository;

  final ProductRepository _productRepository;

  Future<ProductDetails?> getDetails(String productId) async {
    final product = await _productRepository.getProductById(productId);
    if (product == null) return null;
    final information = demoProductInformation(product);
    final paths = productGalleryPaths(
      product.id,
      product.categoryId,
      productName: product.name,
    );
    final exact = hasExactProductPhotos(product.id);
    final imageKind = benchmarkGalleryCounts.containsKey(product.id)
        ? 'عکس آزمون از محصولات متفاوت'
        : exact
        ? 'عکس محصول'
        : 'عکس مشترک از محصول مرتبط';
    return ProductDetails(
      product: product,
      categoryName: productCategoryLabel(product.categoryId),
      description: information.description,
      specifications: information.specifications,
      images: List.generate(
        paths.length,
        (index) => ProductImageReference(
          id: '${product.id}-image-${index + 1}',
          assetPath: paths[index],
          label: '${product.name}، $imageKind ${index + 1} از ${paths.length}',
        ),
      ),
    );
  }
}

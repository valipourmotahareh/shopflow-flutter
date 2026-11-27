import '../entities/product.dart';
import '../models/product_page.dart';
import '../models/product_query.dart';

abstract interface class ProductRepository {
  Future<ProductPage> getProducts(ProductQuery query);

  Future<Product?> getProductById(String id);
}

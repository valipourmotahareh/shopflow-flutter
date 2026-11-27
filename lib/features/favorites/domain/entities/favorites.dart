import 'package:equatable/equatable.dart';

import '../../../catalog/domain/entities/product.dart';

final class Favorites extends Equatable {
  Favorites({Iterable<Product> products = const []})
    : products = Map<String, Product>.unmodifiable({
        for (final product in products) product.id: product,
      });

  final Map<String, Product> products;

  bool contains(String productId) => products.containsKey(productId);

  Favorites add(Product product) =>
      Favorites(products: {...products, product.id: product}.values);

  Favorites remove(String productId) => Favorites(
    products: products.values.where((product) => product.id != productId),
  );

  @override
  List<Object?> get props => [
    for (final product in products.values)
      (
        product.id,
        product.name,
        product.price,
        product.categoryId,
        product.stock,
        product.thumbnailPath,
        product.createdAt,
      ),
  ];
}

import 'package:equatable/equatable.dart';

import '../entities/product.dart';

final class ProductImageReference extends Equatable {
  const ProductImageReference({
    required this.id,
    required this.assetPath,
    required this.label,
  });

  final String id;
  final String assetPath;
  final String label;

  @override
  List<Object?> get props => [id, assetPath, label];
}

final class ProductDetails extends Equatable {
  ProductDetails({
    required this.product,
    required this.description,
    required this.categoryName,
    required Map<String, String> specifications,
    required List<ProductImageReference> images,
  }) : specifications = Map<String, String>.unmodifiable(specifications),
       images = List<ProductImageReference>.unmodifiable(images);

  final Product product;
  final String description;
  final String categoryName;
  final Map<String, String> specifications;
  final List<ProductImageReference> images;

  @override
  List<Object?> get props => [
    (
      product.id,
      product.name,
      product.price,
      product.categoryId,
      product.stock,
      product.thumbnailPath,
      product.createdAt,
    ),
    description,
    categoryName,
    specifications,
    images,
  ];
}

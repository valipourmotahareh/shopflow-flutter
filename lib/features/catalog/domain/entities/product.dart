final class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.categoryId,
    required this.stock,
    required this.thumbnailPath,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int price;
  final String categoryId;
  final int stock;
  final String thumbnailPath;
  final DateTime createdAt;

  bool get isAvailable => stock > 0;
}

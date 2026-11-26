import '../entities/product.dart';

final class ProductPage {
  ProductPage({required List<Product> items, required this.hasMore})
      : items = List.unmodifiable(items);

  final List<Product> items;
  final bool hasMore;
}

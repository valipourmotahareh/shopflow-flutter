import '../entities/product.dart';

final class ProductPage {
  ProductPage({
    required List<Product> items,
    required this.hasMore,
    int? totalCount,
  }) : items = List.unmodifiable(items),
       totalCount = totalCount ?? items.length;

  final List<Product> items;
  final bool hasMore;
  final int totalCount;
}

import '../../domain/entities/product.dart';
import '../../domain/models/product_page.dart';
import '../../domain/models/product_query.dart';
import '../../domain/repositories/product_repository.dart';
import '../sources/mock_product_generator.dart';

final class MockProductRepository implements ProductRepository {
  MockProductRepository({List<Product>? products})
    : _products = List<Product>.unmodifiable(
        products ?? generateMockProducts(),
      );

  final List<Product> _products;
  late final Map<String, Product> _productsById = {
    for (final product in _products) product.id: product,
  };

  ProductQuery? _cachedQuery;
  List<Product> _cachedResults = const [];

  @override
  Future<Product?> getProductById(String id) async => _productsById[id];

  @override
  Future<ProductPage> getProducts(ProductQuery query) async {
    if (query.page < 1) {
      throw ArgumentError.value(query.page, 'page', 'Must be at least 1');
    }

    final criteria = query.copyWith(page: 1);
    if (_cachedQuery != criteria) {
      _cachedResults = _matchingProducts(criteria);
      _cachedQuery = criteria;
    }
    final filtered = _cachedResults;

    final start = (query.page - 1) * ProductQuery.pageSize;
    if (start >= filtered.length) {
      return ProductPage(
        items: const [],
        hasMore: false,
        totalCount: filtered.length,
      );
    }

    return ProductPage(
      items: filtered.skip(start).take(ProductQuery.pageSize).toList(),
      hasMore: start + ProductQuery.pageSize < filtered.length,
      totalCount: filtered.length,
    );
  }

  List<Product> _matchingProducts(ProductQuery query) {
    final search = query.search?.trim().toLowerCase() ?? '';
    final categoryId = query.categoryId;
    final minPrice = query.minPrice;
    final maxPrice = query.maxPrice;
    final filtered = _products.where((product) {
      return (search.isEmpty || product.name.toLowerCase().contains(search)) &&
          (categoryId == null || product.categoryId == categoryId) &&
          (minPrice == null || product.price >= minPrice) &&
          (maxPrice == null || product.price <= maxPrice);
    }).toList();

    filtered.sort((a, b) {
      final comparison = switch (query.sort) {
        ProductSort.priceAscending => a.price.compareTo(b.price),
        ProductSort.priceDescending => b.price.compareTo(a.price),
        ProductSort.newestFirst => b.createdAt.compareTo(a.createdAt),
        ProductSort.oldestFirst => a.createdAt.compareTo(b.createdAt),
      };
      return comparison != 0 ? comparison : a.id.compareTo(b.id);
    });

    return filtered;
  }
}

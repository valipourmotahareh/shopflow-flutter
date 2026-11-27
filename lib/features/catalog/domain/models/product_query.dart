enum ProductSort { priceAscending, priceDescending, newestFirst, oldestFirst }

final class ProductQuery {
  const ProductQuery({
    this.search,
    this.categoryId,
    this.minPrice,
    this.maxPrice,
    this.sort = ProductSort.newestFirst,
    this.page = 1,
  });

  static const int pageSize = 20;

  final String? search;
  final String? categoryId;
  final int? minPrice;
  final int? maxPrice;
  final ProductSort sort;
  final int page;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductQuery &&
          search == other.search &&
          categoryId == other.categoryId &&
          minPrice == other.minPrice &&
          maxPrice == other.maxPrice &&
          sort == other.sort &&
          page == other.page;

  @override
  int get hashCode =>
      Object.hash(search, categoryId, minPrice, maxPrice, sort, page);

  // Clear flags take precedence over replacement values.
  ProductQuery copyWith({
    String? search,
    String? categoryId,
    int? minPrice,
    int? maxPrice,
    ProductSort? sort,
    int? page,
    bool clearSearch = false,
    bool clearCategoryId = false,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
  }) {
    return ProductQuery(
      search: clearSearch ? null : search ?? this.search,
      categoryId: clearCategoryId ? null : categoryId ?? this.categoryId,
      minPrice: clearMinPrice ? null : minPrice ?? this.minPrice,
      maxPrice: clearMaxPrice ? null : maxPrice ?? this.maxPrice,
      sort: sort ?? this.sort,
      page: page ?? this.page,
    );
  }
}

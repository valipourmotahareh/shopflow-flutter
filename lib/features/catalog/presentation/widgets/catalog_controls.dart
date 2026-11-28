import 'package:flutter/material.dart';

import '../../../../core/localization/catalog_text.dart';
import '../../domain/models/product_query.dart';
import '../../domain/models/product_category.dart';

export '../../domain/models/product_category.dart' show catalogCategoryLabels;
import '../formatters/format_toman.dart';

const catalogSortLabels = <ProductSort, String>{
  ProductSort.priceAscending: CatalogText.priceAscending,
  ProductSort.priceDescending: CatalogText.priceDescending,
  ProductSort.newestFirst: CatalogText.newestFirst,
  ProductSort.oldestFirst: CatalogText.oldestFirst,
};

class CatalogControls extends StatelessWidget {
  const CatalogControls({
    super.key,
    required this.searchController,
    required this.query,
    required this.loadedCount,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onOpenFilters,
    required this.onReset,
    required this.onQueryChanged,
  });

  final TextEditingController searchController;
  final ProductQuery query;
  final int loadedCount;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onOpenFilters;
  final VoidCallback onReset;
  final ValueChanged<ProductQuery> onQueryChanged;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: searchController,
        builder: (context, value, child) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('catalog-search'),
                controller: searchController,
                onChanged: onSearchChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onQueryChanged(query),
                decoration: InputDecoration(
                  labelText: CatalogText.search,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('catalog-search-clear'),
                          tooltip: CatalogText.clearSearch,
                          onPressed: onClearSearch,
                          icon: const Icon(Icons.clear),
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('catalog-filters'),
                    onPressed: onOpenFilters,
                    icon: const Icon(Icons.tune),
                    label: const Text(CatalogText.filterButton),
                  ),
                  TextButton(
                    key: const ValueKey('catalog-reset'),
                    onPressed:
                        query == const ProductQuery() &&
                            searchController.text.isEmpty
                        ? null
                        : onReset,
                    child: const Text(CatalogText.clearFilters),
                  ),
                ],
              ),
              Text(
                CatalogText.sortLabel(catalogSortLabels[query.sort]),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (query.search case final search? when search.isNotEmpty)
                    InputChip(
                      key: const ValueKey('catalog-active-search'),
                      label: Text(
                        CatalogText.searchLabel(search),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onDeleted: onClearSearch,
                    ),
                  if (query.categoryId case final category?)
                    InputChip(
                      key: const ValueKey('catalog-active-category'),
                      label: Text(catalogCategoryLabels[category] ?? category),
                      onDeleted: () =>
                          onQueryChanged(query.copyWith(clearCategoryId: true)),
                    ),
                  if (query.minPrice case final minimum?)
                    InputChip(
                      key: const ValueKey('catalog-active-min'),
                      label: Text(CatalogText.minimumLabel(formatToman(minimum))),
                      onDeleted: () =>
                          onQueryChanged(query.copyWith(clearMinPrice: true)),
                    ),
                  if (query.maxPrice case final maximum?)
                    InputChip(
                      key: const ValueKey('catalog-active-max'),
                      label: Text(CatalogText.maximumLabel(formatToman(maximum))),
                      onDeleted: () =>
                          onQueryChanged(query.copyWith(clearMaxPrice: true)),
                    ),
                  if (query.sort != ProductSort.newestFirst)
                    InputChip(
                      key: const ValueKey('catalog-active-sort'),
                      label: Text(catalogSortLabels[query.sort] ?? ''),
                      onDeleted: () => onQueryChanged(
                        query.copyWith(sort: ProductSort.newestFirst),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}

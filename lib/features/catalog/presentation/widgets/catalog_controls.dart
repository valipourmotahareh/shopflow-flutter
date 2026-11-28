import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';

import '../../domain/models/product_query.dart';
import '../../domain/models/product_category.dart';

export '../../domain/models/product_category.dart' show catalogCategoryLabels;
import '../formatters/format_toman.dart';

Map<ProductSort, String> catalogSortLabels(BuildContext context) => {
  ProductSort.priceAscending: context.l10n.catalogPriceAscending,
  ProductSort.priceDescending: context.l10n.catalogPriceDescending,
  ProductSort.newestFirst: context.l10n.catalogNewestFirst,
  ProductSort.oldestFirst: context.l10n.catalogOldestFirst,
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
                  labelText: context.l10n.catalogSearch,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('catalog-search-clear'),
                          tooltip: context.l10n.catalogClearSearch,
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
                    label: Text(context.l10n.catalogFilterButton),
                  ),
                  TextButton(
                    key: const ValueKey('catalog-reset'),
                    onPressed:
                        query == const ProductQuery() &&
                            searchController.text.isEmpty
                        ? null
                        : onReset,
                    child: Text(context.l10n.catalogClearFilters),
                  ),
                ],
              ),
              Text(
                context.l10n.catalogSortLabel(
                  catalogSortLabels(context)[query.sort] ?? '',
                ),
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
                        context.l10n.catalogSearchLabel(search),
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
                      label: Text(
                        context.l10n.catalogMinimumLabel(
                          formatToman(minimum, l10n: context.l10n),
                        ),
                      ),
                      onDeleted: () =>
                          onQueryChanged(query.copyWith(clearMinPrice: true)),
                    ),
                  if (query.maxPrice case final maximum?)
                    InputChip(
                      key: const ValueKey('catalog-active-max'),
                      label: Text(
                        context.l10n.catalogMaximumLabel(
                          formatToman(maximum, l10n: context.l10n),
                        ),
                      ),
                      onDeleted: () =>
                          onQueryChanged(query.copyWith(clearMaxPrice: true)),
                    ),
                  if (query.sort != ProductSort.newestFirst)
                    InputChip(
                      key: const ValueKey('catalog-active-sort'),
                      label: Text(catalogSortLabels(context)[query.sort] ?? ''),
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

import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';

import '../../domain/models/product_query.dart';
import 'catalog_controls.dart';

class CatalogFilterSheet extends StatefulWidget {
  const CatalogFilterSheet({super.key, required this.query});

  final ProductQuery query;

  @override
  State<CatalogFilterSheet> createState() => _CatalogFilterSheetState();
}

class _CatalogFilterSheetState extends State<CatalogFilterSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _minimum;
  late final TextEditingController _maximum;
  late String _category;
  late ProductSort _sort;

  @override
  void initState() {
    super.initState();
    _minimum = TextEditingController(text: _tomanInput(widget.query.minPrice));
    _maximum = TextEditingController(text: _tomanInput(widget.query.maxPrice));
    _category = widget.query.categoryId ?? '';
    _sort = widget.query.sort;
  }

  @override
  void dispose() {
    _minimum.dispose();
    _maximum.dispose();
    super.dispose();
  }

  void _apply() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final minimum = _parseToman(_minimum.text);
    final maximum = _parseToman(_maximum.text);
    Navigator.of(context).pop(
      widget.query.copyWith(
        categoryId: _category,
        clearCategoryId: _category.isEmpty,
        minPrice: minimum,
        clearMinPrice: minimum == null,
        maxPrice: maximum,
        clearMaxPrice: maximum == null,
        sort: _sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: Directionality.of(context),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.catalogFilterTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: const ValueKey('catalog-category'),
                  initialValue: _category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.l10n.catalogCategory,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: '',
                      child: Text(context.l10n.catalogAllCategories),
                    ),
                    for (final entry in catalogCategoryLabels.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    if (_category.isNotEmpty &&
                        !catalogCategoryLabels.containsKey(_category))
                      DropdownMenuItem(
                        value: _category,
                        child: Text(_category),
                      ),
                  ],
                  onChanged: (value) => setState(() => _category = value ?? ''),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('catalog-min-price'),
                  controller: _minimum,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.l10n.catalogMinPrice,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _priceError(value ?? '', context),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('catalog-max-price'),
                  controller: _maximum,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.l10n.catalogMaxPrice,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final error = _priceError(value ?? '', context);
                    if (error != null) return error;
                    final minimum = _parseToman(_minimum.text);
                    final maximum = _parseToman(value ?? '');
                    return minimum != null &&
                            maximum != null &&
                            minimum > maximum
                        ? context.l10n.catalogInvalidRange
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ProductSort>(
                  key: const ValueKey('catalog-sort'),
                  initialValue: _sort,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.l10n.catalogSort,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final entry in catalogSortLabels(context).entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _sort = value);
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const ValueKey('catalog-apply-filters'),
                  onPressed: _apply,
                  child: Text(context.l10n.catalogApplyFilters),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String _tomanInput(int? rials) => rials == null
    ? ''
    : rials % 10 == 0
    ? '${rials ~/ 10}'
    : '${rials ~/ 10}.${rials % 10}';

String? _priceError(String value, BuildContext context) =>
    value.trim().isEmpty || _parseToman(value) != null
    ? null
    : context.l10n.catalogInvalidPrice;

int? _parseToman(String value) {
  var normalized = value.trim();
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  for (var digit = 0; digit < 10; digit++) {
    normalized = normalized
        .replaceAll(persian[digit], '$digit')
        .replaceAll(arabic[digit], '$digit');
  }
  if (!RegExp(
    r'^(?:[0-9]+|[0-9]{1,3}(?:[,٬][0-9]{3})+)(?:[.٫][0-9])?$',
  ).hasMatch(normalized)) {
    return null;
  }
  final parts = normalized.replaceAll(RegExp('[,٬]'), '').split(RegExp('[.٫]'));
  final rials =
      BigInt.parse(parts.first) * BigInt.from(10) +
      BigInt.parse(parts.length == 2 ? parts[1] : '0');
  // Keep integer amounts exact on both native Dart and the web.
  return rials > BigInt.from(9007199254740991) ? null : rials.toInt();
}

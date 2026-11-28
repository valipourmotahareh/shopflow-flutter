import 'package:flutter/material.dart';

import '../../../../core/localization/localizations_context.dart';
import '../../domain/models/product_details.dart';
import '../formatters/format_toman.dart';
import 'product_gallery.dart';

class ProductDetailsContent extends StatelessWidget {
  const ProductDetailsContent({super.key, required this.details});

  final ProductDetails details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      key: const ValueKey('product-details-scroll'),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProductGallery(
                  key: ValueKey(details.product.id),
                  images: details.images,
                ),
                const SizedBox(height: 24),
                Text(
                  details.product.name,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    Text(
                      details.categoryName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      details.product.isAvailable
                          ? context.l10n.catalogStock(
                              details.product.stock,
                            )
                          : context.l10n.appUnavailable,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: details.product.isAvailable
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  formatToman(
                    details.product.price,
                    l10n: context.l10n,
                  ),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  context.l10n.catalogDescription,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  details.description,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 28),
                Text(
                  context.l10n.catalogSpecifications,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final specification
                    in details.specifications.entries)
                  _SpecificationRow(
                    label: specification.key,
                    value: specification.value,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecificationRow extends StatelessWidget {
  const _SpecificationRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: textTheme.bodyMedium)),
          const SizedBox(width: 16),
          Expanded(flex: 3, child: Text(value, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

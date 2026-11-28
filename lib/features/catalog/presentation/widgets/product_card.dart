import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/product_thumbnail.dart';
import '../../domain/entities/product.dart';
import '../../domain/models/product_category.dart';
import '../../../cart/presentation/widgets/add_to_cart_button.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../formatters/format_toman.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, this.onTap});

  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1.25,
                  child: ProductThumbnail(assetPath: product.thumbnailPath),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          productCategoryLabel(product.categoryId),
                          key: ValueKey('product-category-${product.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatToman(product.price, l10n: context.l10n),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          product.isAvailable
                              ? context.l10n.catalogAvailable
                              : context.l10n.appUnavailable,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: product.isAvailable
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: AddToCartButton(
                            product: product,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          top: 4,
          end: 4,
          child: Material(
            color: theme.colorScheme.surface,
            shape: const CircleBorder(),
            child: FavoriteButton(productId: product.id),
          ),
        ),
      ],
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/localization/localizations_context.dart';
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

  static const _imageAspectRatio = 1.25;
  // Catalog previews trade excess pixel density for smaller GPU textures.
  static const _thumbnailDecodePixelRatio = 2.0;
  static const _contentPadding = 12.0;
  static const _categoryGap = 4.0;
  static const _sectionGap = 8.0;
  static const _nameMaxLines = 3;
  static const _priceMaxLines = 2;

  static double heightFor(BuildContext context, double width) {
    final textTheme = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double lineHeight(TextStyle? style) {
      // Include both scripts to account for fallback font metrics in the grid.
      final painter = TextPainter(
        text: TextSpan(text: 'آگ ۱۲۳ ABC', style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        locale: Localizations.localeOf(context),
        maxLines: 1,
      )..layout();
      final height = math.max(
        painter.height,
        scaler.scale(style?.fontSize ?? 14) * 1.5,
      );
      painter.dispose();
      return height.ceilToDouble();
    }

    final buttonHeight = math.max(48.0, lineHeight(textTheme.labelLarge) + 16);
    final smallLineHeight = lineHeight(textTheme.bodySmall);
    final priceStyle = textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    );
    return (width / _imageAspectRatio +
            _contentPadding * 2 +
            lineHeight(textTheme.bodyMedium) * _nameMaxLines +
            smallLineHeight * 2 +
            lineHeight(priceStyle) * _priceMaxLines +
            _categoryGap +
            _sectionGap * 2 +
            buttonHeight +
            4)
        .ceilToDouble();
  }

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
                  aspectRatio: _imageAspectRatio,
                  child: ProductThumbnail(
                    assetPath: product.thumbnailPath,
                    maxDecodePixelRatio: _thumbnailDecodePixelRatio,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(_contentPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: _nameMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: _categoryGap),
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
                          maxLines: _priceMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: _sectionGap),
                        Text(
                          product.isAvailable
                              ? context.l10n.catalogAvailable
                              : context.l10n.appUnavailable,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: product.isAvailable
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: _sectionGap),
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

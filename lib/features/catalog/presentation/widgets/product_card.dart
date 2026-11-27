import 'package:flutter/material.dart';

import '../../domain/entities/product.dart';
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
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: theme.colorScheme.onSurfaceVariant,
          semanticLabel: 'تصویر محصول در دسترس نیست',
        ),
      ),
    );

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
                  child: LayoutBuilder(
                    builder: (context, constraints) => Image.asset(
                      product.thumbnailPath,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      cacheWidth:
                          (constraints.maxWidth *
                                  MediaQuery.devicePixelRatioOf(context))
                              .ceil(),
                      frameBuilder:
                          (context, child, frame, synchronouslyLoaded) =>
                              frame == null ? placeholder : child,
                      errorBuilder: (context, error, stackTrace) => placeholder,
                    ),
                  ),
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
                        const Spacer(),
                        Text(
                          formatToman(product.price),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          product.isAvailable ? 'موجود' : 'ناموجود',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: product.isAvailable
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: AddToCartButton(product: product),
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

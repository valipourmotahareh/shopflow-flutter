import 'package:flutter/material.dart';

import '../../../catalog/presentation/formatters/format_toman.dart';
import '../../domain/entities/cart_item.dart';

class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.busy,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final bool busy;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    final theme = Theme.of(context);
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          semanticLabel: 'تصویر محصول در دسترس نیست',
        ),
      ),
    );
    return Card(
      key: ValueKey('cart-item-${product.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox.square(
                    dimension: 72,
                    child: Image.asset(
                      product.thumbnailPath,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      cacheWidth: (72 * MediaQuery.devicePixelRatioOf(context))
                          .ceil(),
                      frameBuilder:
                          (context, child, frame, synchronouslyLoaded) =>
                              frame == null ? placeholder : child,
                      errorBuilder: (context, error, stack) => placeholder,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text('قیمت واحد: ${formatToman(product.price)}'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton.filledTonal(
                  key: ValueKey('cart-increment-${product.id}'),
                  tooltip: 'افزایش تعداد ${product.name}',
                  onPressed: !busy && item.quantity < product.stock
                      ? onIncrement
                      : null,
                  icon: const Icon(Icons.add),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'تعداد: ${item.quantity}',
                    key: ValueKey('cart-quantity-${product.id}'),
                  ),
                ),
                IconButton.filledTonal(
                  key: ValueKey('cart-decrement-${product.id}'),
                  tooltip: item.quantity == 1
                      ? 'حذف آخرین عدد ${product.name}'
                      : 'کاهش تعداد ${product.name}',
                  onPressed: busy ? null : onDecrement,
                  icon: const Icon(Icons.remove),
                ),
                TextButton.icon(
                  key: ValueKey('cart-remove-${product.id}'),
                  onPressed: busy ? null : onRemove,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('حذف'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'جمع این محصول: ${formatToman(item.totalAmount)}',
              style: theme.textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}

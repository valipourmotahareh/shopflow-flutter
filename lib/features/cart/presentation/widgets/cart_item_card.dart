import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/product_thumbnail.dart';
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
                    child: ProductThumbnail(assetPath: product.thumbnailPath),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.cartUnitPrice(
                          formatToman(product.price, l10n: context.l10n),
                        ),
                      ),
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
                  tooltip: context.l10n.cartIncrement(product.name),
                  onPressed: !busy && item.quantity < product.stock
                      ? onIncrement
                      : null,
                  icon: const Icon(Icons.add),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.l10n.cartQuantity(item.quantity),
                    key: ValueKey('cart-quantity-${product.id}'),
                  ),
                ),
                IconButton.filledTonal(
                  key: ValueKey('cart-decrement-${product.id}'),
                  tooltip: item.quantity == 1
                      ? context.l10n.cartRemoveLast(product.name)
                      : context.l10n.cartDecrement(product.name),
                  onPressed: busy ? null : onDecrement,
                  icon: const Icon(Icons.remove),
                ),
                TextButton.icon(
                  key: ValueKey('cart-remove-${product.id}'),
                  onPressed: busy ? null : onRemove,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(context.l10n.cartRemove),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.cartItemTotal(
                formatToman(item.totalAmount, l10n: context.l10n),
              ),
              style: theme.textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}

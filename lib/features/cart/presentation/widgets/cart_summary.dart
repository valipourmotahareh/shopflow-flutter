import 'package:flutter/material.dart';

import '../../../../core/localization/localizations_context.dart';
import '../../../catalog/presentation/formatters/format_toman.dart';
import '../cubit/cart_state.dart';

class CartSummary extends StatelessWidget {
  const CartSummary({super.key, required this.state});

  final CartState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n.cartTotalCount(state.totalItemCount)),
        const SizedBox(height: 8),
        Text(
          context.l10n.cartTotalAmount(
            formatToman(state.totalAmount, l10n: context.l10n),
          ),
          key: const ValueKey('cart-total'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    ),
  );
}

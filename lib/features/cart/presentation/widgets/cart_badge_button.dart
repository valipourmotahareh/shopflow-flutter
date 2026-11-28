import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';

class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => BlocSelector<CartCubit, CartState, int>(
    selector: (state) => state.totalItemCount,
    builder: (context, count) => Semantics(
      label: context.l10n.appCartCount(count),
      child: IconButton(
        key: const ValueKey('cart-access'),
        tooltip: context.l10n.appCartTitle,
        onPressed: onPressed,
        icon: Badge.count(
          count: count,
          isLabelVisible: count > 0,
          child: const Icon(Icons.shopping_bag_outlined),
        ),
      ),
    ),
  );
}

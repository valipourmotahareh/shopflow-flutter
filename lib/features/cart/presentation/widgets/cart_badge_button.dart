import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';

class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => BlocBuilder<CartCubit, CartState>(
    builder: (context, state) => Semantics(
      label: 'سبد خرید، ${state.totalItemCount} کالا',
      child: OutlinedButton.icon(
        key: const ValueKey('cart-access'),
        onPressed: onPressed,
        icon: Badge.count(
          count: state.totalItemCount,
          isLabelVisible: state.totalItemCount > 0,
          child: const Icon(Icons.shopping_cart_outlined),
        ),
        label: const Text('سبد خرید'),
      ),
    ),
  );
}

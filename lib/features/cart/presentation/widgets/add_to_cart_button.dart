import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../catalog/domain/entities/product.dart';
import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';

class AddToCartButton extends StatefulWidget {
  const AddToCartButton({super.key, required this.product});

  final Product product;

  @override
  State<AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<AddToCartButton> {
  bool _pending = false;

  Future<void> _submit({required bool restoring}) async {
    final cubit = context.read<CartCubit>();
    if (_pending ||
        cubit.state.operationStatus is CartOperationLoading ||
        cubit.state.status is CartLoading) {
      return;
    }
    // The Cubit serializes writes asynchronously; latch this control immediately
    // so two taps before the next rebuild cannot enqueue duplicate additions.
    setState(() => _pending = true);
    try {
      if (restoring) {
        await cubit.restore();
      } else {
        await cubit.addProduct(widget.product.id);
      }
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CartCubit, CartState>(
    listenWhen: (previous, current) =>
        previous.operationStatus != current.operationStatus,
    listener: (context, state) {
      final operation = state.operationStatus;
      if (operation is CartOperationFailure &&
          operation.operation == CartOperation.add &&
          operation.productId == widget.product.id &&
          ModalRoute.of(context)?.isCurrent == true) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(operation.message)));
      }
    },
    builder: (context, state) {
      final quantity = state.cart.quantities[widget.product.id] ?? 0;
      final restoring =
          state.status is CartFailure ||
          state.operationStatus is CartOperationFailure;
      final busy =
          _pending ||
          state.status is CartInitial ||
          state.status is CartLoading ||
          state.operationStatus is CartOperationLoading;
      final atLimit = quantity >= widget.product.stock;
      return FilledButton.tonalIcon(
        key: ValueKey('cart-add-${widget.product.id}'),
        onPressed:
            !busy && (restoring || (widget.product.isAvailable && !atLimit))
            ? () => _submit(restoring: restoring)
            : null,
        icon: busy
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                restoring ? Icons.refresh : Icons.add_shopping_cart,
                size: 18,
              ),
        label: Text(
          restoring
              ? 'بازیابی سبد'
              : !widget.product.isAvailable
              ? 'افزودن ممکن نیست'
              : atLimit
              ? 'سقف موجودی'
              : quantity > 0
              ? 'افزودن ($quantity)'
              : 'افزودن به سبد',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    },
  );
}

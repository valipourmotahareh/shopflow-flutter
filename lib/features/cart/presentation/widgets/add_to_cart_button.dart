import '../../../../core/localization/localized_message.dart';
import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../catalog/domain/entities/product.dart';
import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';

class AddToCartButton extends StatefulWidget {
  const AddToCartButton({
    super.key,
    required this.product,
    this.compact = false,
    this.style,
  });

  final Product product;
  final bool compact;
  final ButtonStyle? style;

  @override
  State<AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<AddToCartButton> {
  bool _pending = false;

  int _quantity(CartState state) =>
      state.items
          .where((item) => item.product.id == widget.product.id)
          .firstOrNull
          ?.quantity ??
      0;

  Future<void> _submit({required bool restoring}) async {
    final cubit = context.read<CartCubit>();
    if (_pending ||
        (cubit.state.operationStatus is CartOperationLoading &&
            (cubit.state.operationStatus as CartOperationLoading).productId ==
                widget.product.id) ||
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
    buildWhen: (previous, current) {
      Object selected(CartState state) => (
        _quantity(state),
        state.status,
        state.operationStatus is CartOperationLoading &&
            (state.operationStatus as CartOperationLoading).productId ==
                widget.product.id,
        state.operationStatus is CartOperationFailure &&
            (state.operationStatus as CartOperationFailure).productId ==
                widget.product.id,
      );
      return selected(previous) != selected(current);
    },
    listenWhen: (previous, current) =>
        previous.operationStatus != current.operationStatus,
    listener: (context, state) {
      final operation = state.operationStatus;
      if (operation is CartOperationFailure &&
          operation.operation == CartOperation.add &&
          operation.productId == widget.product.id &&
          ModalRoute.of(context)?.isCurrent == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizeMessage(context.l10n, operation.code)),
          ),
        );
      }
    },
    builder: (context, state) {
      final quantity = _quantity(state);
      final restoring =
          state.status is CartFailure ||
          state.operationStatus is CartOperationFailure &&
              (state.operationStatus as CartOperationFailure).productId ==
                  widget.product.id;
      final busy =
          _pending ||
          state.status is CartInitial ||
          state.status is CartLoading ||
          state.operationStatus is CartOperationLoading &&
              (state.operationStatus as CartOperationLoading).productId ==
                  widget.product.id;
      final atLimit = quantity >= widget.product.stock;
      return FilledButton.tonalIcon(
        key: ValueKey('cart-add-${widget.product.id}'),
        style:
            widget.style ??
            (widget.compact
                ? FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 48),
                  )
                : null),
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
              ? context.l10n.cartRestoreShort
              : !widget.product.isAvailable
              ? (widget.compact
                    ? context.l10n.appUnavailable
                    : context.l10n.cartCannotAdd)
              : atLimit
              ? context.l10n.cartStockLimit
              : quantity > 0
              ? context.l10n.cartAddQuantity(quantity)
              : widget.compact
              ? context.l10n.cartAdd
              : context.l10n.cartAddToCart,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    },
  );
}

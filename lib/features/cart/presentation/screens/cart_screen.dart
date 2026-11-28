import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/cart_text.dart';
import '../../../../core/localization/app_text.dart';
import '../../../catalog/presentation/formatters/format_toman.dart';
import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';
import '../widgets/cart_item_card.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _pending = false;

  Future<void> _run(Future<void> Function(CartCubit) action) async {
    final cubit = context.read<CartCubit>();
    if (_pending ||
        cubit.state.status is CartLoading ||
        cubit.state.operationStatus is CartOperationLoading) {
      return;
    }
    setState(() => _pending = true);
    try {
      await action(cubit);
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text(AppText.cartTitle)),
      body: SafeArea(
        top: false,
        child: BlocBuilder<CartCubit, CartState>(
          builder: (context, state) {
            final loading =
                state.status is CartInitial || state.status is CartLoading;
            final busy =
                _pending ||
                loading ||
                state.operationStatus is CartOperationLoading;
            final message = switch (state.status) {
              CartFailure(:final message) => message,
              _ => switch (state.operationStatus) {
                CartOperationFailure(:final message) => message,
                _ => null,
              },
            };
            if (loading && state.items.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: CartText.restore,
                ),
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    SizedBox(
                      height: 4,
                      child: busy
                          ? const LinearProgressIndicator(
                              semanticsLabel: CartText.saving,
                            )
                          : null,
                    ),
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          if (message != null)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Text(
                                      message,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      CartText.restoreHint,
                                      textAlign: TextAlign.center,
                                    ),
                                    TextButton.icon(
                                      key: const ValueKey('cart-restore'),
                                      onPressed: busy
                                          ? null
                                          : () => _run(
                                              (cubit) => cubit.restore(),
                                            ),
                                      icon: const Icon(Icons.refresh),
                                      label: const Text(CartText.restore),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (state.items.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.shopping_cart_outlined,
                                        size: 64,
                                      ),
                                      SizedBox(height: 16),
                                      Text(CartText.empty),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.all(16),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate((
                                  context,
                                  index,
                                ) {
                                  final item = state.items[index];
                                  // Reconcile failed writes before applying another delta.
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: CartItemCard(
                                      item: item,
                                      busy: busy || message != null,
                                      onIncrement: () => _run(
                                        (cubit) => cubit.incrementQuantity(
                                          item.product.id,
                                        ),
                                      ),
                                      onDecrement: () => _run(
                                        (cubit) => cubit.decrementQuantity(
                                          item.product.id,
                                        ),
                                      ),
                                      onRemove: () => _run(
                                        (cubit) => cubit.removeProduct(
                                          item.product.id,
                                        ),
                                      ),
                                    ),
                                  );
                                }, childCount: state.items.length),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (state.items.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(CartText.totalCount(state.totalItemCount)),
                            const SizedBox(height: 8),
                            Text(
                              CartText.totalAmount(formatToman(state.totalAmount)),
                              key: const ValueKey('cart-total'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

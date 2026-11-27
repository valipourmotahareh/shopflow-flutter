import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../cart/presentation/widgets/add_to_cart_button.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/navigation/app_destination.dart';
import '../cubit/product_details_cubit.dart';
import '../cubit/product_details_status.dart';
import '../formatters/format_toman.dart';
import '../widgets/product_gallery.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';

class ProductDetailsScreen extends StatelessWidget {
  const ProductDetailsScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('جزئیات محصول'),
          actions: [
            CartBadgeButton(
              onPressed: () {
                final navigation = AppNavigation.maybeOf(context);
                if (navigation != null) {
                  navigation.open(const SectionDestination(AppSection.cart));
                } else {
                  Navigator.of(context).pushNamed('/cart');
                }
              },
            ),
            FavoriteButton(productId: productId),
          ],
        ),
        body: SafeArea(
          top: false,
          child: BlocBuilder<ProductDetailsCubit, ProductDetailsStatus>(
            builder: (context, status) => switch (status) {
              ProductDetailsInitial() ||
              ProductDetailsLoading() => const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'بارگذاری جزئیات محصول',
                ),
              ),
              ProductDetailsNotFound() => const Center(
                child: Text('محصول پیدا نشد.'),
              ),
              ProductDetailsFailure(:final message) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            context.read<ProductDetailsCubit>().load(productId),
                        child: const Text('تلاش دوباره'),
                      ),
                    ],
                  ),
                ),
              ),
              ProductDetailsSuccess(:final details) => SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            details.product.name,
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            formatToman(details.product.price),
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text('دسته‌بندی: ${details.categoryName}'),
                          Text(
                            details.product.isAvailable
                                ? 'موجودی: ${details.product.stock}'
                                : 'ناموجود',
                          ),
                          const SizedBox(height: 16),
                          ProductGallery(
                            key: ValueKey(details.product.id),
                            images: details.images,
                          ),
                          AddToCartButton(product: details.product),
                          const SizedBox(height: 24),
                          Text('توضیحات', style: textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(details.description),
                          const SizedBox(height: 24),
                          Text('مشخصات', style: textTheme.titleMedium),
                          for (final specification
                              in details.specifications.entries)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: Text(specification.key)),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(specification.value)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}

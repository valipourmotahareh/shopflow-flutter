import '../../../../core/localization/localized_message.dart';
import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/navigation/app_destination.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../cart/presentation/widgets/add_to_cart_button.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../cubit/product_details_cubit.dart';
import '../cubit/product_details_status.dart';
import '../formatters/format_toman.dart';
import '../widgets/product_gallery.dart';

class ProductDetailsScreen extends StatelessWidget {
  const ProductDetailsScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: Directionality.of(context),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            context.l10n.catalogDetailsTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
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
            BlocBuilder<ProductDetailsCubit, ProductDetailsStatus>(
              builder: (context, status) => status is ProductDetailsSuccess
                  ? FavoriteButton(productId: status.details.product.id)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: BlocBuilder<ProductDetailsCubit, ProductDetailsStatus>(
            builder: (context, status) => switch (status) {
              ProductDetailsInitial() || ProductDetailsLoading() => Center(
                child: CircularProgressIndicator(
                  semanticsLabel: context.l10n.catalogLoadingDetails,
                ),
              ),
              ProductDetailsNotFound() => Center(
                child: Text(context.l10n.appProductNotFound),
              ),
              ProductDetailsFailure(:final code) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        localizeMessage(context.l10n, code),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            context.read<ProductDetailsCubit>().load(productId),
                        child: Text(context.l10n.appRetry),
                      ),
                    ],
                  ),
                ),
              ),
              ProductDetailsSuccess(:final details) => SingleChildScrollView(
                key: const ValueKey('product-details-scroll'),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProductGallery(
                            key: ValueKey(details.product.id),
                            images: details.images,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            details.product.name,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              Text(
                                details.categoryName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                details.product.isAvailable
                                    ? context.l10n.catalogStock(
                                        details.product.stock,
                                      )
                                    : context.l10n.appUnavailable,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: details.product.isAvailable
                                      ? theme.colorScheme.onSurfaceVariant
                                      : theme.colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            formatToman(
                              details.product.price,
                              l10n: context.l10n,
                            ),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            context.l10n.catalogDescription,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            details.description,
                            style: theme.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 28),
                          Text(
                            context.l10n.catalogSpecifications,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          for (final specification
                              in details.specifications.entries)
                            _SpecificationRow(
                              label: specification.key,
                              value: specification.value,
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
        bottomNavigationBar:
            BlocBuilder<ProductDetailsCubit, ProductDetailsStatus>(
              builder: (context, status) {
                if (status is! ProductDetailsSuccess) {
                  return const SizedBox.shrink();
                }
                return SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 688),
                      child: SizedBox(
                        width: double.infinity,
                        child: AddToCartButton(
                          product: status.details.product,
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }
}

class _SpecificationRow extends StatelessWidget {
  const _SpecificationRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: textTheme.bodyMedium)),
          const SizedBox(width: 16),
          Expanded(flex: 3, child: Text(value, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

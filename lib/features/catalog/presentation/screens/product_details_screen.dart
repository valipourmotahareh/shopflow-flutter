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
import '../widgets/product_details_content.dart';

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
              onPressed: () => AppNavigation.of(
                context,
              ).open(const SectionDestination(AppSection.cart)),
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
              ProductDetailsSuccess(:final details) => ProductDetailsContent(
                details: details,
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

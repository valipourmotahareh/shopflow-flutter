import '../../../../core/localization/localized_message.dart';
import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../catalog/presentation/formatters/format_toman.dart';
import '../../../../core/presentation/widgets/product_thumbnail.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/navigation/app_destination.dart';
import '../../../account/presentation/widgets/sign_in_prompt.dart';
import '../cubit/favorites_cubit.dart';
import '../cubit/favorites_state.dart';
import '../widgets/favorite_button.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: Directionality.of(context),
      child: Scaffold(
        appBar: AppBar(title: Text(context.l10n.appFavoritesTitle)),
        body: SafeArea(
          top: false,
          child: BlocBuilder<FavoritesCubit, FavoritesState>(
            builder: (context, state) {
              if (state.status is FavoritesGuest) {
                return SignInPrompt(
                  title: context.l10n.favoritesPersonalFavorites,
                  message: context.l10n.favoritesSignInHint,
                );
              }
              final cubit = context.read<FavoritesCubit>();
              final products = state.favorites.products.values.toList(
                growable: false,
              );
              final loading =
                  state.status is FavoritesInitial ||
                  state.status is FavoritesLoading;
              if (loading && products.isEmpty) {
                return Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: context.l10n.favoritesRestore,
                  ),
                );
              }
              final restoreFailure = state.status;
              final operationFailure = state.operationStatus;
              return Column(
                children: [
                  if (loading ||
                      state.operationStatus is FavoritesOperationLoading)
                    const LinearProgressIndicator(),
                  if (restoreFailure is FavoritesFailure)
                    MaterialBanner(
                      content: Text(
                        localizeMessage(context.l10n, restoreFailure.code),
                      ),
                      actions: [
                        TextButton(
                          onPressed: cubit.restore,
                          child: Text(context.l10n.appRetry),
                        ),
                      ],
                    )
                  else if (operationFailure is FavoritesOperationFailure)
                    MaterialBanner(
                      content: Text(
                        localizeMessage(context.l10n, operationFailure.code),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => cubit.retryOperation(
                            operationFailure.operation,
                            operationFailure.productId,
                          ),
                          child: Text(context.l10n.appRetry),
                        ),
                      ],
                    ),
                  Expanded(
                    child: products.isEmpty
                        ? Center(
                            child: Text(
                              restoreFailure is FavoritesFailure
                                  ? context.l10n.favoritesUnavailable
                                  : context.l10n.favoritesEmpty,
                            ),
                          )
                        : ListView.builder(
                            itemCount: products.length,
                            itemBuilder: (context, index) {
                              final product = products[index];
                              return ListTile(
                                key: ValueKey(product.id),
                                leading: SizedBox.square(
                                  dimension: 64,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: ProductThumbnail(
                                      assetPath: product.thumbnailPath,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  product.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  formatToman(
                                    product.price,
                                    l10n: context.l10n,
                                  ),
                                ),
                                trailing: FavoriteButton(productId: product.id),
                                onTap: () {
                                  final navigation = AppNavigation.maybeOf(
                                    context,
                                  );
                                  if (navigation != null) {
                                    navigation.open(
                                      ProductDestination(product.id),
                                    );
                                  } else {
                                    Navigator.of(context).pushNamed(
                                      '/products/${Uri.encodeComponent(product.id)}',
                                    );
                                  }
                                },
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

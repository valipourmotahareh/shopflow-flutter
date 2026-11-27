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
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('علاقه‌مندی‌ها')),
        body: SafeArea(
          top: false,
          child: BlocBuilder<FavoritesCubit, FavoritesState>(
            builder: (context, state) {
              if (state.status is FavoritesGuest) {
                return const SignInPrompt(
                  title: 'علاقه‌مندی‌های شخصی شما',
                  message: 'برای ذخیره و مشاهدهٔ علاقه‌مندی‌ها وارد حساب شوید.',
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
                return const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'بازیابی علاقه‌مندی‌ها',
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
                      content: Text(restoreFailure.message),
                      actions: [
                        TextButton(
                          onPressed: cubit.restore,
                          child: const Text('تلاش دوباره'),
                        ),
                      ],
                    )
                  else if (operationFailure is FavoritesOperationFailure)
                    MaterialBanner(
                      content: Text(operationFailure.message),
                      actions: [
                        TextButton(
                          onPressed: () => cubit.retryOperation(
                            operationFailure.operation,
                            operationFailure.productId,
                          ),
                          child: const Text('تلاش دوباره'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: products.isEmpty
                        ? Center(
                            child: Text(
                              restoreFailure is FavoritesFailure
                                  ? 'علاقه‌مندی‌ها قابل بازیابی نیستند.'
                                  : 'هنوز علاقه‌مندی‌ای ندارید.',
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
                                subtitle: Text(formatToman(product.price)),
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

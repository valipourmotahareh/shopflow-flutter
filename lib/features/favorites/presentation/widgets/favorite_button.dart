import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/favorites_text.dart';
import '../../../../core/localization/app_text.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../cubit/favorites_cubit.dart';
import '../cubit/favorites_state.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FavoritesCubit, FavoritesState>(
      buildWhen: (previous, current) {
        Object? relevantOperation(FavoritesState state) {
          final operation = state.operationStatus;
          return switch (operation) {
            FavoritesOperationLoading(:final productId) ||
            FavoritesOperationFailure(
              :final productId,
            ) => productId == this.productId ? operation : null,
            _ => null,
          };
        }

        return previous.userId != current.userId ||
            previous.status != current.status ||
            previous.isFavorite(productId) != current.isFavorite(productId) ||
            relevantOperation(previous) != relevantOperation(current);
      },
      listenWhen: (previous, current) =>
          current.operationStatus is FavoritesOperationFailure &&
          current.operationStatus != previous.operationStatus,
      listener: (context, state) {
        final failure = state.operationStatus;
        // Inactive routes also share the Cubit, but only the visible route
        // should report an operation failure to the user.
        if (failure is! FavoritesOperationFailure ||
            failure.productId != productId ||
            !(ModalRoute.of(context)?.isCurrent ?? true)) {
          return;
        }
        final cubit = context.read<FavoritesCubit>();
        final navigation = AppNavigation.maybeOf(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            action: SnackBarAction(
              label: AppText.retry,
              onPressed: () => navigation != null
                  ? navigation.favorite(productId)
                  : cubit.retryOperation(failure.operation, productId),
            ),
          ),
        );
      },
      builder: (context, state) {
        final cubit = context.read<FavoritesCubit>();
        final selected = state.isFavorite(productId);
        final restoring =
            state.status is FavoritesInitial ||
            state.status is FavoritesLoading;
        final restoreFailure = state.status;
        final operationFailure = state.operationStatus;
        return IconButton(
          key: ValueKey('favorite-$productId'),
          isSelected: selected,
          icon: Icon(
            restoreFailure is FavoritesFailure
                ? Icons.refresh
                : Icons.favorite_border,
          ),
          selectedIcon: Icon(
            restoreFailure is FavoritesFailure ? Icons.refresh : Icons.favorite,
          ),
          color: selected ? Theme.of(context).colorScheme.primary : null,
          tooltip: restoreFailure is FavoritesFailure
              ? restoreFailure.message
              : restoring
              ? FavoritesText.restoring
              : selected
              ? FavoritesText.remove
              : FavoritesText.add,
          onPressed:
              restoring ||
                  (operationFailure is FavoritesOperationLoading &&
                      operationFailure.productId == productId)
              ? null
              : () {
                  final navigation = AppNavigation.maybeOf(context);
                  if (navigation != null) {
                    navigation.favorite(productId);
                  } else if (restoreFailure is FavoritesFailure) {
                    cubit.restore();
                  } else if (operationFailure is FavoritesOperationFailure &&
                      operationFailure.productId == productId) {
                    cubit.retryOperation(operationFailure.operation, productId);
                  } else {
                    cubit.toggle(productId);
                  }
                },
        );
      },
    );
  }
}

import '../core/localization/localized_message.dart';
import '../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/cart/presentation/cubit/cart_cubit.dart';
import '../features/cart/presentation/cubit/cart_state.dart';
import '../features/account/presentation/cubit/auth_cubit.dart';
import '../features/account/presentation/cubit/auth_state.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.children,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<Widget> children;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    buildWhen: (a, b) => a.session != b.session,
    builder: (context, state) {
      final restoring =
          state.session is AuthInitial || state.session is AuthRestoring;
      return Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: restoring,
            child: PopScope(
              canPop: selectedIndex == 0,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop) onDestinationSelected(0);
              },
              child: Scaffold(
                body: Column(
                  children: [
                    if (state.session case AuthRestoreFailure(:final code))
                      MaterialBanner(
                        content: Text(localizeMessage(context.l10n, code)),
                        actions: [
                          TextButton(
                            onPressed: context.read<AuthCubit>().restore,
                            child: Text(context.l10n.accountRestoreSession),
                          ),
                        ],
                      ),
                    Expanded(
                      child: IndexedStack(
                        index: selectedIndex,
                        children: children,
                      ),
                    ),
                  ],
                ),
                bottomNavigationBar: BlocSelector<CartCubit, CartState, int>(
                  selector: (state) => state.cart.totalItemCount,
                  builder: (context, count) => NavigationBar(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (index) {
                      FocusManager.instance.primaryFocus?.unfocus();
                      onDestinationSelected(index);
                    },
                    destinations: [
                      NavigationDestination(
                        key: ValueKey('tab-catalog'),
                        icon: Icon(Icons.storefront_outlined),
                        selectedIcon: Icon(Icons.storefront),
                        label: context.l10n.appStoreTitle,
                      ),
                      NavigationDestination(
                        key: ValueKey('tab-favorites'),
                        icon: Icon(Icons.favorite_border),
                        selectedIcon: Icon(Icons.favorite),
                        label: context.l10n.appFavoritesTitle,
                      ),
                      NavigationDestination(
                        key: const ValueKey('tab-cart'),
                        icon: Semantics(
                          label: context.l10n.appCartCount(count),
                          child: Badge(
                            key: const ValueKey('cart-access'),
                            isLabelVisible: count > 0,
                            label: Text('$count'),
                            child: const Icon(Icons.shopping_bag_outlined),
                          ),
                        ),
                        label: context.l10n.appCartTitle,
                      ),
                      NavigationDestination(
                        key: ValueKey('account-access'),
                        icon: Icon(Icons.person_outline),
                        selectedIcon: Icon(Icons.person),
                        label: context.l10n.appAccountTitle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (restoring)
            Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      semanticsLabel: context.l10n.accountRestoringSessionLabel,
                    ),
                    SizedBox(height: 16),
                    Text(context.l10n.accountRestoringSession),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/localization/account_text.dart';
import '../core/localization/app_text.dart';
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
                    if (state.session case AuthRestoreFailure(:final message))
                      MaterialBanner(
                        content: Text(message),
                        actions: [
                          TextButton(
                            onPressed: context.read<AuthCubit>().restore,
                            child: const Text(AccountText.restoreSession),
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
                      const NavigationDestination(
                        key: ValueKey('tab-catalog'),
                        icon: Icon(Icons.storefront_outlined),
                        selectedIcon: Icon(Icons.storefront),
                        label: AppText.storeTitle,
                      ),
                      const NavigationDestination(
                        key: ValueKey('tab-favorites'),
                        icon: Icon(Icons.favorite_border),
                        selectedIcon: Icon(Icons.favorite),
                        label: AppText.favoritesTitle,
                      ),
                      NavigationDestination(
                        key: const ValueKey('tab-cart'),
                        icon: Semantics(
                          label: AppText.cartCount(count),
                          child: Badge(
                            key: const ValueKey('cart-access'),
                            isLabelVisible: count > 0,
                            label: Text('$count'),
                            child: const Icon(Icons.shopping_bag_outlined),
                          ),
                        ),
                        label: AppText.cartTitle,
                      ),
                      const NavigationDestination(
                        key: ValueKey('account-access'),
                        icon: Icon(Icons.person_outline),
                        selectedIcon: Icon(Icons.person),
                        label: AppText.accountTitle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (restoring)
            const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      semanticsLabel: AccountText.restoringSessionLabel,
                    ),
                    SizedBox(height: 16),
                    Text(AccountText.restoringSession),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class AuthAppShell extends StatelessWidget {
  const AuthAppShell({
    super.key,
    required this.child,
    required this.onAccountPressed,
    this.onNotificationsPressed,
    this.cartAction,
  });

  final Widget child;
  final VoidCallback onAccountPressed;
  final VoidCallback? onNotificationsPressed;
  final Widget? cartAction;

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    builder: (context, state) {
      final restoring =
          state.session is AuthInitial || state.session is AuthRestoring;
      final failure = state.session;
      return Stack(
        fit: StackFit.expand,
        children: [
          Column(
            children: [
              // Reserve space for account controls instead of covering route
              // content or the ScaffoldMessenger's SnackBar actions.
              Expanded(
                child: Offstage(offstage: restoring, child: child),
              ),
              if (!restoring && failure is AuthRestoreFailure)
                Material(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            failure.message,
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: context.read<AuthCubit>().restore,
                          child: const Text('بازیابی نشست'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!restoring)
                Material(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Align(
                        heightFactor: 1,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            if (cartAction case final action?) action,
                            if (onNotificationsPressed != null)
                              OutlinedButton.icon(
                                key: const ValueKey('notifications-access'),
                                onPressed: onNotificationsPressed,
                                icon: const Icon(Icons.notifications_outlined),
                                label: const Text('اعلان‌ها'),
                              ),
                            FilledButton.icon(
                              key: const ValueKey('account-access'),
                              onPressed: onAccountPressed,
                              label: const Text('حساب کاربری'),
                              icon: Icon(
                                failure is AuthRestoreFailure
                                    ? Icons.error_outline
                                    : Icons.person_outline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (restoring)
            const Material(
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('ShopFlow'),
                      SizedBox(height: 24),
                      CircularProgressIndicator(
                        semanticsLabel: 'بازیابی نشست آزمایشی',
                      ),
                      SizedBox(height: 16),
                      Text(
                        'در حال بازیابی نشست آزمایشی…',
                        textDirection: TextDirection.rtl,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

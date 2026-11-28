import '../../../../core/localization/localized_message.dart';
import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/demo_account.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.user});

  final DemoUser user;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: Directionality.of(context),
    child: Scaffold(
      appBar: AppBar(title: Text(context.l10n.accountProfileTitle)),
      body: SafeArea(
        top: false,
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            final busy = state.operation is AuthOperationLoading;
            final failure = state.operation;
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.account_circle_outlined, size: 72),
                      const SizedBox(height: 16),
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        user.email,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.accountProfileId(user.id),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Text(context.l10n.accountDemoProfileDescription),
                      const SizedBox(height: 24),
                      if (failure is AuthOperationFailure) ...[
                        Text(
                          localizeMessage(context.l10n, failure.code),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      FilledButton(
                        key: const ValueKey('logout-submit'),
                        onPressed: busy
                            ? null
                            : context.read<AuthCubit>().logout,
                        child: Text(
                          busy
                              ? context.l10n.accountSigningOut
                              : context.l10n.accountSignOut,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

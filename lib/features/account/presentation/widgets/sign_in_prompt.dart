import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';

import '../../../../core/navigation/app_navigation.dart';
import '../screens/login_screen.dart';

class SignInPrompt extends StatelessWidget {
  const SignInPrompt({super.key, required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_person_outlined, size: 48),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const ValueKey('sign-in-action'),
              onPressed: () {
                final navigation = AppNavigation.maybeOf(context);
                if (navigation != null) {
                  navigation.authenticate();
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<bool>(
                      builder: (_) => const LoginScreen(returnOnSuccess: true),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.login),
              label: Text(context.l10n.accountSignInToAccount),
            ),
          ],
        ),
      ),
    ),
  );
}

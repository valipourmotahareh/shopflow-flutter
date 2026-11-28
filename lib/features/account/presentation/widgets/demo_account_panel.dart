import 'package:flutter/material.dart';

import '../../../../core/localization/localizations_context.dart';
import '../../domain/demo_account.dart';

class DemoAccountPanel extends StatelessWidget {
  const DemoAccountPanel({super.key, required this.onUseDemo});

  final VoidCallback? onUseDemo;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        context.l10n.accountDemoAccountTitle,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      Text(context.l10n.accountDemoAccountDescription),
      const SizedBox(height: 8),
      SelectableText(
        context.l10n.accountDemoCredentials(demoEmail, demoPassword),
        textDirection: TextDirection.ltr,
      ),
      OutlinedButton.icon(
        onPressed: onUseDemo,
        icon: const Icon(Icons.science_outlined),
        label: Text(context.l10n.accountUseDemoAccount),
      ),
    ],
  );
}

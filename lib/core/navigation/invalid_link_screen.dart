import '../localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'app_navigation.dart';
import 'app_destination.dart';

class InvalidLinkScreen extends StatelessWidget {
  const InvalidLinkScreen({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: Directionality.of(context),
    child: Scaffold(
      appBar: AppBar(title: Text(context.l10n.appInvalidLinkTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.link_off, size: 56),
              const SizedBox(height: 16),
              Text(
                context.l10n.appInvalidLinkMessage,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final navigation = AppNavigation.maybeOf(context);
                  if (navigation != null) {
                    navigation.open(
                      const SectionDestination(AppSection.catalog),
                    );
                  } else {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
                child: Text(context.l10n.appBackToProducts),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

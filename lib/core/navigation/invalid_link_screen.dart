import 'package:flutter/material.dart';
import '../localization/app_text.dart';
import 'app_navigation.dart';
import 'app_destination.dart';

class InvalidLinkScreen extends StatelessWidget {
  const InvalidLinkScreen({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text(AppText.invalidLinkTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.link_off, size: 56),
              const SizedBox(height: 16),
              const Text(
                AppText.invalidLinkMessage,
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
                child: const Text(AppText.backToProducts),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

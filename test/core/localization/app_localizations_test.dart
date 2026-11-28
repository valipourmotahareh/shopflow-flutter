import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/errors/app_message_code.dart';
import 'package:shopflow/core/localization/localized_message.dart';
import 'package:shopflow/l10n/app_localizations.dart';

void main() {
  for (final locale in const [Locale('fa'), Locale('en')]) {
    testWidgets('localizes messages and direction for ${locale.languageCode}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) {
              final strings = AppLocalizations.of(context)!;
              return Scaffold(
                body: Column(
                  children: [
                    Text(strings.catalogImagePosition(2, 300)),
                    Text(strings.appCartCount(1)),
                    Text(strings.appCartCount(200)),
                    Text(
                      localizeMessage(
                        strings,
                        AppMessageCode.cartRestoreFailed,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      expect(
        Directionality.of(context),
        locale.languageCode == 'fa' ? TextDirection.rtl : TextDirection.ltr,
      );
      final strings = AppLocalizations.of(context)!;
      expect(strings.catalogImagePosition(2, 300), contains('300'));
      expect(strings.appCartCount(1), isNot(strings.appCartCount(200)));
      expect(
        localizeMessage(strings, AppMessageCode.cartRestoreFailed),
        isNotEmpty,
      );
    });
  }
}

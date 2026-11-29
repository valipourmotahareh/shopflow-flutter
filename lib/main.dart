import 'package:flutter/widgets.dart';

import 'app/shop_flow_app.dart';
import 'core/di/app_composition_root.dart';
import 'core/telemetry/error_reporting.dart';
import 'core/telemetry/firebase_telemetry.dart';

export 'app/shop_flow_app.dart' show ShopFlowApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final telemetry = await initializeTelemetry();
  if (telemetry.crashReportingAvailable) {
    installErrorReporting(telemetry.errorReporter);
  }
  runApp(
    ShopFlowApp(
      createCompositionRoot: (locale) =>
          AppCompositionRoot(analytics: telemetry.analytics, locale: locale),
    ),
  );
}

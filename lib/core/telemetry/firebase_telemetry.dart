import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'analytics.dart';
import 'error_reporting.dart';

final class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService(this._analytics);
  final FirebaseAnalytics _analytics;

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object> parameters = const {},
  }) => _analytics.logEvent(
    // Firebase reserves notification_open for its own notification events.
    name: name == 'notification_open' ? 'demo_notification_open' : name,
    parameters: parameters.isEmpty ? null : parameters,
  );
}

final class FirebaseErrorReporter implements ErrorReporter {
  FirebaseErrorReporter(this._crashlytics);
  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) => _crashlytics.recordError(error, stackTrace, fatal: fatal);
}

final class Telemetry {
  const Telemetry({
    this.analytics = const Analytics(),
    this.errorReporter = const DisabledErrorReporter(),
    this.crashReportingAvailable = false,
  });

  final Analytics analytics;
  final ErrorReporter errorReporter;
  final bool crashReportingAvailable;
}

/// Disabled unless explicitly enabled. A failed or absent configuration leaves
/// the offline demo usable. [initialize] is the bootstrap seam for tests.
Future<Telemetry> initializeTelemetry({
  bool enabled = const bool.fromEnvironment('FIREBASE_ENABLED'),
  FirebaseOptions? options,
  Future<Telemetry> Function()? initialize,
}) async {
  if (!enabled) return const Telemetry();
  try {
    if (initialize != null) return await initialize();
    await Firebase.initializeApp(options: options);
    // Never touch service singletons before the default Firebase app exists.
    final firebaseAnalytics = FirebaseAnalytics.instance;
    await firebaseAnalytics.setAnalyticsCollectionEnabled(true);
    final analytics = Analytics(FirebaseAnalyticsService(firebaseAnalytics));
    final crashSupported =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (!crashSupported) return Telemetry(analytics: analytics);
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(true);
    return Telemetry(
      analytics: analytics,
      errorReporter: FirebaseErrorReporter(crashlytics),
      crashReportingAvailable: true,
    );
  } catch (_) {
    debugPrint('Firebase telemetry unavailable; continuing in disabled mode.');
    return const Telemetry();
  }
}

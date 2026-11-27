import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/core/telemetry/error_reporting.dart';
import 'package:shopflow/core/telemetry/firebase_telemetry.dart';

final class FakeFirebaseAnalytics extends Fake implements FirebaseAnalytics {
  String? name;
  Map<String, Object>? parameters;

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    List<AnalyticsEventItem>? items,
    AnalyticsCallOptions? callOptions,
  }) async {
    this.name = name;
    this.parameters = parameters;
  }
}

final class FakeFirebaseCrashlytics extends Fake
    implements FirebaseCrashlytics {
  Object? error;
  StackTrace? stack;
  bool? fatal;

  @override
  Future<void> recordError(
    Object? exception,
    StackTrace? stack, {
    Object? reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {
    error = exception;
    this.stack = stack;
    this.fatal = fatal;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Firebase adapter forwards exact event name and parameters without a user identifier',
    () async {
      final sdk = FakeFirebaseAnalytics();
      final adapter = FirebaseAnalyticsService(sdk);
      await adapter.logEvent(
        'product_view',
        parameters: {'product_id': 'cream'},
      );
      expect(sdk.name, 'product_view');
      expect(sdk.parameters, {'product_id': 'cream'});
      await adapter.logEvent('logout');
      expect(sdk.name, 'logout');
      expect(sdk.parameters, isNull);
    },
  );

  test(
    'Firebase adapter aliases notification_open without changing its contract',
    () async {
      final sdk = FakeFirebaseAnalytics();
      final adapter = FirebaseAnalyticsService(sdk);
      final parameters = <String, Object>{
        'notification_id': 'demo-product-001',
        'notification_type': 'product',
      };
      final internalName = AnalyticsEvent.notificationOpen.eventName;

      await adapter.logEvent(internalName, parameters: parameters);

      expect(internalName, 'notification_open');
      expect(sdk.name, 'demo_notification_open');
      expect(sdk.parameters, same(parameters));
      expect(parameters, {
        'notification_id': 'demo-product-001',
        'notification_type': 'product',
      });
    },
  );

  test('Firebase error adapter forwards stack and fatality', () async {
    final sdk = FakeFirebaseCrashlytics();
    final adapter = FirebaseErrorReporter(sdk);
    final error = StateError('demo');
    final stack = StackTrace.current;
    await adapter.recordError(error, stack, fatal: true);
    expect(sdk.error, same(error));
    expect(sdk.stack, same(stack));
    expect(sdk.fatal, isTrue);
    await adapter.recordError(error, stack);
    expect(sdk.fatal, isFalse);
  });

  test(
    'real SDK bootstrap without native configuration safely falls back',
    () async {
      final result = await initializeTelemetry(enabled: true);
      expect(result.crashReportingAvailable, isFalse);
      expect(result.errorReporter, isA<DisabledErrorReporter>());
      result.analytics.track(AnalyticsEvent.productView);
    },
  );
}

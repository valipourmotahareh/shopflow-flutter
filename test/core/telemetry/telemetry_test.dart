import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/core/telemetry/error_reporting.dart';
import 'package:shopflow/core/telemetry/firebase_telemetry.dart';

import 'telemetry_test_fixtures.dart';

final class RecordingErrors implements ErrorReporter {
  final errors = <({Object error, StackTrace stack, bool fatal})>[];
  bool fail = false;

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) async {
    errors.add((error: error, stack: stackTrace, fatal: fatal));
    if (fail) throw StateError('reporting failed');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'disabled bootstrap never initializes Firebase or installs handlers',
    () async {
      var called = false;
      final original = FlutterError.onError;
      final telemetry = await initializeTelemetry(
        enabled: false,
        initialize: () async {
          called = true;
          throw StateError('must not initialize');
        },
      );
      telemetry.analytics.track(AnalyticsEvent.login);
      await telemetry.errorReporter.recordError(
        StateError('demo'),
        StackTrace.current,
      );
      expect(called, isFalse);
      expect(telemetry.crashReportingAvailable, isFalse);
      expect(FlutterError.onError, same(original));
    },
  );

  test(
    'failed Firebase configuration falls back without blocking startup',
    () async {
      final telemetry = await initializeTelemetry(
        enabled: true,
        initialize: () async {
          throw StateError('missing configuration');
        },
      );
      expect(telemetry.errorReporter, isA<DisabledErrorReporter>());
      expect(telemetry.crashReportingAvailable, isFalse);
    },
  );

  test(
    'bootstrap waits for initialization before exposing initialized services',
    () async {
      final gate = Completer<Telemetry>();
      var completed = false;
      final future = initializeTelemetry(
        enabled: true,
        initialize: () => gate.future,
      )..then((_) => completed = true);
      await Future<void>.value();
      expect(completed, isFalse);
      final expected = Telemetry(
        analytics: Analytics(RecordingAnalytics()),
        errorReporter: RecordingErrors(),
        crashReportingAvailable: true,
      );
      gate.complete(expected);
      expect(await future, same(expected));
    },
  );

  test(
    'all event names match the contract and parameters are immutable snapshots',
    () async {
      final service = RecordingAnalytics();
      final analytics = Analytics(service);
      final parameters = <String, Object>{'product_id': 'cream'};
      for (final event in AnalyticsEvent.values) {
        analytics.track(event, parameters: parameters);
      }
      parameters['product_id'] = 'changed';
      expect(service.events.map((event) => event.name), [
        'product_view',
        'product_search',
        'favorite_add',
        'favorite_remove',
        'cart_add',
        'notification_received',
        'notification_open',
        'login',
        'logout',
      ]);
      expect(
        service.events.every(
          (event) => event.parameters['product_id'] == 'cream',
        ),
        isTrue,
      );
      expect(
        () => service.events.first.parameters.clear(),
        throwsUnsupportedError,
      );
    },
  );

  test('sync and async adapter errors are isolated', () async {
    final service = RecordingAnalytics()..throwSynchronously = true;
    Analytics(service).track(AnalyticsEvent.login);
    service.throwSynchronously = false;
    service.fail = true;
    Analytics(service).track(AnalyticsEvent.logout);
    await Future<void>.delayed(Duration.zero);
    expect(service.events.single.name, 'logout');
  });

  test(
    'global handlers preserve normal handling and isolate reporter failures',
    () async {
      final dispatcher = PlatformDispatcher.instance;
      final originalFlutter = FlutterError.onError;
      final originalAsync = dispatcher.onError;
      var frameworkCalls = 0;
      var asyncCalls = 0;
      void previousFlutter(FlutterErrorDetails details) {
        frameworkCalls++;
      }

      bool previousAsync(Object error, StackTrace stack) {
        asyncCalls++;
        return false;
      }

      FlutterError.onError = previousFlutter;
      dispatcher.onError = previousAsync;
      final reporter = RecordingErrors()..fail = true;
      final restore = installErrorReporting(reporter);
      try {
        final error = StateError('test crash');
        final stack = StackTrace.current;
        FlutterError.onError?.call(
          FlutterErrorDetails(exception: error, stack: stack),
        );
        expect(dispatcher.onError?.call(error, stack), isFalse);
        await Future<void>.delayed(Duration.zero);
        expect(frameworkCalls, 1);
        expect(asyncCalls, 1);
        expect(reporter.errors.length, 2);
        expect(
          reporter.errors.every(
            (entry) => entry.fatal && identical(entry.error, error),
          ),
          isTrue,
        );
        restore();
        expect(FlutterError.onError, same(previousFlutter));
        expect(dispatcher.onError, same(previousAsync));
      } finally {
        restore();
        FlutterError.onError = originalFlutter;
        dispatcher.onError = originalAsync;
      }
    },
  );
}

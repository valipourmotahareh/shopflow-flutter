import 'dart:async';

import 'package:flutter/foundation.dart';

abstract interface class ErrorReporter {
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  });
}

final class DisabledErrorReporter implements ErrorReporter {
  const DisabledErrorReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) async {}
}

Future<void> _reportSafely(
  ErrorReporter reporter,
  Object error,
  StackTrace stack, {
  required bool fatal,
}) async {
  try {
    await reporter.recordError(error, stack, fatal: fatal);
  } catch (_) {
    // Reporting failures must not recursively enter the global error handlers.
  }
}

/// Keeps existing framework logging and the previous async handled/unhandled
/// decision. The returned callback restores handlers owned by this installation.
VoidCallback installErrorReporting(ErrorReporter reporter) {
  final previousFlutter = FlutterError.onError;
  final dispatcher = PlatformDispatcher.instance;
  final previousAsync = dispatcher.onError;
  void flutterHandler(FlutterErrorDetails details) {
    try {
      (previousFlutter ?? FlutterError.presentError)(details);
    } finally {
      unawaited(
        _reportSafely(
          reporter,
          details.exception,
          details.stack ?? StackTrace.current,
          fatal: true,
        ),
      );
    }
  }

  bool asyncHandler(Object error, StackTrace stack) {
    unawaited(_reportSafely(reporter, error, stack, fatal: true));
    return previousAsync?.call(error, stack) ?? false;
  }

  FlutterError.onError = flutterHandler;
  dispatcher.onError = asyncHandler;
  return () {
    if (FlutterError.onError == flutterHandler) {
      FlutterError.onError = previousFlutter;
    }
    if (dispatcher.onError == asyncHandler) dispatcher.onError = previousAsync;
  };
}

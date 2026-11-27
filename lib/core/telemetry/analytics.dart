import 'dart:async';

enum AnalyticsEvent {
  productView('product_view'),
  productSearch('product_search'),
  favoriteAdd('favorite_add'),
  favoriteRemove('favorite_remove'),
  cartAdd('cart_add'),
  notificationReceived('notification_received'),
  notificationOpen('notification_open'),
  login('login'),
  logout('logout');

  const AnalyticsEvent(this.eventName);
  final String eventName;
}

abstract interface class AnalyticsService {
  Future<void> logEvent(
    String name, {
    Map<String, Object> parameters = const {},
  });
}

final class DisabledAnalytics implements AnalyticsService {
  const DisabledAnalytics();

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object> parameters = const {},
  }) async {}
}

/// Dispatches without delaying business operations, including when an adapter
/// throws synchronously or returns a failed/slow future.
final class Analytics {
  const Analytics([this._service = const DisabledAnalytics()]);
  final AnalyticsService _service;

  void track(
    AnalyticsEvent event, {
    Map<String, Object> parameters = const {},
  }) {
    unawaited(_dispatch(event, Map<String, Object>.unmodifiable(parameters)));
  }

  Future<void> _dispatch(
    AnalyticsEvent event,
    Map<String, Object> parameters,
  ) async {
    try {
      await _service.logEvent(event.eventName, parameters: parameters);
    } catch (_) {
      // Telemetry is best effort and must not change the operation's outcome.
    }
  }
}

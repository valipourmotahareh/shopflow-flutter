import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_message_code.dart';
import '../../../../core/telemetry/analytics.dart';
import '../../domain/entities/demo_notification.dart';
import '../../domain/entities/notification_tap.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/services/system_notification_gateway.dart';
import 'notifications_state.dart';

final class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({
    required NotificationRepository repository,
    required SystemNotificationGateway platform,
    Analytics analytics = const Analytics(),
  }) : _repository = repository,
       _platform = platform,
       _analytics = analytics,
       super(NotificationsState());

  final NotificationRepository _repository;
  final SystemNotificationGateway _platform;
  final Analytics _analytics;
  Future<void> _pending = Future<void>.value();
  Future<void>? _platformReady;
  Future<void> _scopeReady = Future<void>.value();
  final _opening = <String>{};
  int _scopeVersion = 0;
  bool _scopeInitialized = false;
  bool _closing = false;
  bool _platformInitialized = false;

  Future<void> initialize(void Function(NotificationTap) onTap) =>
      _platformReady ??= _initialize(onTap);

  Future<void> _initialize(void Function(NotificationTap) onTap) async {
    try {
      final initial = await _platform.initialize((tap) {
        if (!_closing && !isClosed) onTap(tap);
      });
      _platformInitialized = true;
      if (initial != null && !_closing && !isClosed) onTap(initial);
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            platform: const NotificationPlatformUnavailable(
              AppMessageCode.notificationPlatformUnavailable,
            ),
          ),
        );
      }
    }
  }

  Future<T?> _enqueue<T>(Future<T> Function() action) {
    if (_closing || isClosed) return Future<T?>.value();
    final result = _pending.then((_) => action());
    _pending = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

  Future<void> setUser(String? userId) {
    if (_closing || isClosed) return Future<void>.value();
    if (_scopeInitialized && state.userId == userId) return _scopeReady;
    _scopeInitialized = true;
    final version = ++_scopeVersion;
    // Fail closed immediately; an old read/write may still be finishing.
    emit(NotificationsState(userId: userId, platform: state.platform));
    _scopeReady = _enqueue(() async {
      if (version != _scopeVersion) return;
      await _restore(version);
      await _protectPrivateNotifications(version);
    });
    return _scopeReady;
  }

  Future<void> restore() => _enqueue(() async {
    final version = _scopeVersion;
    await _restore(version);
    await _protectPrivateNotifications(version);
  });

  Future<void> _restore(int version) async {
    emit(state.copyWith(status: const NotificationsLoading()));
    try {
      final items = await _repository.load(state.userId);
      if (version != _scopeVersion) return;
      emit(state.copyWith(items: items, status: const NotificationsReady()));
    } catch (_) {
      if (version != _scopeVersion) return;
      emit(
        state.copyWith(
          status: const NotificationsFailure(
            AppMessageCode.notificationRestoreFailed,
          ),
        ),
      );
    }
  }

  Future<void> _protectPrivateNotifications(int version) async {
    try {
      await _platformReady;
      final ids = await _repository.privateSystemIdsExcept(state.userId);
      if (version != _scopeVersion) return;
      for (final id in ids) {
        await _platform.cancel(id);
      }
    } catch (_) {
      if (version != _scopeVersion) return;
      emit(
        state.copyWith(
          platform: const NotificationPlatformUnavailable(
            AppMessageCode.notificationCleanupFailed,
          ),
        ),
      );
    }
  }

  Future<void> requestPermission() => _enqueue(() async {
    emit(state.copyWith(operation: const NotificationOperationLoading()));
    await _requestPermission();
    emit(state.copyWith(operation: const NotificationOperationIdle()));
  });

  Future<bool> _requestPermission() async {
    await _platformReady;
    if (!_platformInitialized) return false;
    try {
      final allowed = await _platform.requestPermission();
      emit(
        state.copyWith(
          platform: allowed
              ? const NotificationPermissionGranted()
              : const NotificationPermissionDenied(),
        ),
      );
      return allowed;
    } catch (_) {
      emit(
        state.copyWith(
          platform: const NotificationPlatformUnavailable(
            AppMessageCode.notificationPermissionUnavailable,
          ),
        ),
      );
      return false;
    }
  }

  Future<void> deliver(DemoNotificationType type) {
    final version = _scopeVersion;
    final userId = state.userId;
    return _enqueue(() async {
      if (version != _scopeVersion) return;
      if (type == DemoNotificationType.account && userId == null) {
        emit(
          state.copyWith(
            operation: const NotificationOperationFailure(
              AppMessageCode.notificationAccountRequired,
            ),
          ),
        );
        return;
      }
      await _deliver(
        () => _repository.deliverDemo(type, userId: userId),
        version,
      );
    });
  }

  Future<void> receive(DemoNotification notification) {
    final version = _scopeVersion;
    return _enqueue(() async {
      if (version != _scopeVersion || !notification.isVisibleTo(state.userId)) {
        return;
      }
      await _deliver(
        () async =>
            await _repository.receive(notification) ? notification : null,
        version,
      );
    });
  }

  Future<void> _deliver(
    Future<DemoNotification?> Function() accept,
    int version,
  ) async {
    emit(state.copyWith(operation: const NotificationOperationLoading()));
    DemoNotification? notification;
    try {
      notification = await accept();
    } catch (_) {
      if (version == _scopeVersion) {
        emit(
          state.copyWith(
            operation: const NotificationOperationFailure(
              AppMessageCode.notificationSaveFailed,
            ),
          ),
        );
      }
      return;
    }
    if (notification == null) {
      if (version == _scopeVersion) {
        emit(state.copyWith(operation: const NotificationOperationIdle()));
      }
      return;
    }
    // A receipt is logged only after a successful, new persistence operation.
    _analytics.track(
      AnalyticsEvent.notificationReceived,
      parameters: {
        'notification_id': notification.id,
        'notification_type': notification.type.name,
      },
    );
    if (version != _scopeVersion) return;
    await _restore(version);
    if (version != _scopeVersion) return;
    var code = AppMessageCode.notificationSavedWithoutPermission;
    if (await _requestPermission()) {
      if (version != _scopeVersion) return;
      try {
        await _platform.show(notification);
        if (version != _scopeVersion) {
          if (notification.systemId case final id?) await _platform.cancel(id);
          return;
        }
        code = AppMessageCode.notificationSavedAndRequested;
      } catch (_) {
        code = AppMessageCode.notificationDisplayFailed;
        emit(state.copyWith(platform: NotificationPlatformUnavailable(code)));
      }
    }
    if (version == _scopeVersion) {
      emit(state.copyWith(operation: NotificationOperationSuccess(code)));
    }
  }

  Future<DemoNotification?> open(NotificationTap tap) async {
    if (_closing || !_opening.add(tap.id)) return null;
    final version = _scopeVersion;
    final userId = state.userId;
    try {
      return await _enqueue<DemoNotification?>(() async {
        if (version != _scopeVersion ||
            (tap.ownerId != null && tap.ownerId != userId)) {
          return null;
        }
        try {
          final items = await _repository.load(userId);
          final item = items
              .where(
                (item) =>
                    item.id == tap.id && item.recipientUserId == tap.ownerId,
              )
              .firstOrNull;
          if (item == null || version != _scopeVersion) return null;
          await _repository.markRead(item.id, userId);
          if (version != _scopeVersion) return null;
          await _restore(version);
          if (version != _scopeVersion) return null;
          if (item.systemId case final id?) {
            try {
              await _platformReady;
              await _platform.cancel(id);
            } catch (_) {
              // The persisted read receipt remains valid.
            }
          }
          if (version != _scopeVersion) return null;
          _analytics.track(
            AnalyticsEvent.notificationOpen,
            parameters: {
              'notification_id': item.id,
              'notification_type': item.type.name,
            },
          );
          emit(state.copyWith(operation: const NotificationOperationIdle()));
          return item;
        } catch (_) {
          if (version == _scopeVersion) {
            emit(
              state.copyWith(
                operation: const NotificationOperationFailure(
                  AppMessageCode.notificationReadFailed,
                ),
              ),
            );
          }
          return null;
        }
      });
    } finally {
      _opening.remove(tap.id);
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _pending;
    _platform.dispose();
    await super.close();
  }
}

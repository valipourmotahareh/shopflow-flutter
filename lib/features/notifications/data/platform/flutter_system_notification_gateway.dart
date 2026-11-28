import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../../core/localization/notification_text.dart';
import '../../../../core/localization/app_text.dart';
import '../../domain/entities/demo_notification.dart';
import '../../domain/entities/notification_tap.dart';
import '../../domain/services/system_notification_gateway.dart';
import 'notification_payload.dart';

final class FlutterSystemNotificationGateway
    implements SystemNotificationGateway {
  FlutterSystemNotificationGateway({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final _handledTapIds = <String>{};
  void Function(NotificationTap)? _onTap;
  bool _disposed = false;

  static const _channels = {
    DemoNotificationType.product: AndroidNotificationChannel(
      'shopflow_product_v1',
      AppText.catalogTitle,
      description: NotificationText.productChannelDescription,
      importance: Importance.high,
    ),
    DemoNotificationType.general: AndroidNotificationChannel(
      'shopflow_general_v1',
      NotificationText.generalChannel,
      description: NotificationText.generalChannelDescription,
      importance: Importance.high,
    ),
    DemoNotificationType.account: AndroidNotificationChannel(
      'shopflow_account_v1',
      AppText.accountTitle,
      description: NotificationText.accountChannelDescription,
      importance: Importance.high,
    ),
  };

  NotificationTap? _consume(String? payload) {
    final tap = parseNotificationPayload(payload);
    if (_disposed || tap == null || !_handledTapIds.add(tap.id)) return null;
    return tap;
  }

  @override
  Future<NotificationTap?> initialize(
    void Function(NotificationTap) onTap,
  ) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      throw UnsupportedError(
        'Local notifications are configured for Android/iOS only',
      );
    }
    _onTap = onTap;
    final initialized = await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_shopflow'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          defaultPresentAlert: true,
          defaultPresentBanner: true,
          defaultPresentList: true,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        // Body taps bring the UI isolate to foreground; no background action
        // isolate or remote delivery service is needed for this local demo.
        final tap = _consume(response.payload);
        if (tap != null) _onTap?.call(tap);
      },
    );
    if (initialized != true) {
      throw StateError('Local notification initialization failed');
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    for (final channel in _channels.values) {
      await android?.createNotificationChannel(channel);
    }
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp == true
        ? _consume(launch?.notificationResponse?.payload)
        : null;
  }

  @override
  Future<bool> requestPermission() async {
    if (_disposed) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return false;
  }

  @override
  Future<void> show(DemoNotification notification) async {
    if (_disposed) return;
    notification.validateDelivery();
    final systemId = notification.systemId;
    if (systemId == null) {
      throw const FormatException('Missing system identity');
    }
    final channel = _channels[notification.type];
    if (channel == null) {
      throw const FormatException('Unknown notification channel');
    }
    final private = notification.type == DemoNotificationType.account;
    // Private contents never leave the inbox. Even if OS cancellation fails,
    // a guest/other account only sees a generic sign-in prompt in the tray.
    await _plugin.show(
      systemId,
      private ? NotificationText.privateTitle : notification.title,
      private ? NotificationText.privateMessage : notification.message,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          icon: 'ic_stat_shopflow',
          importance: Importance.high,
          priority: Priority.high,
          autoCancel: true,
          visibility: private
              ? NotificationVisibility.private
              : NotificationVisibility.public,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
        ),
      ),
      payload: encodeNotificationPayload(
        NotificationTap(
          id: notification.id,
          ownerId: notification.recipientUserId,
        ),
      ),
    );
  }

  @override
  Future<void> cancel(int systemId) => _plugin.cancel(systemId);

  @override
  void dispose() {
    _disposed = true;
    _onTap = null;
  }
}

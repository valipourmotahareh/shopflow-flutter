import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/entities/demo_notification.dart';
import '../../domain/entities/notification_tap.dart';
import '../../domain/services/system_notification_gateway.dart';
import 'notification_payload.dart';

final class FlutterSystemNotificationGateway
    implements SystemNotificationGateway {
  FlutterSystemNotificationGateway({
    FlutterLocalNotificationsPlugin? plugin,
    Locale locale = const Locale('fa'),
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _locale = locale;

  final FlutterLocalNotificationsPlugin _plugin;
  final Locale _locale;
  AppLocalizations? _localizations;
  Future<AppLocalizations> get _strings async =>
      _localizations ??= await AppLocalizations.delegate.load(_locale);
  final _handledTapIds = <String>{};
  void Function(NotificationTap)? _onTap;
  bool _disposed = false;

  Map<DemoNotificationType, AndroidNotificationChannel> _channels(
    AppLocalizations text,
  ) => {
    DemoNotificationType.product: AndroidNotificationChannel(
      'shopflow_product_v1',
      text.appCatalogTitle,
      description: text.notificationProductChannelDescription,
      importance: Importance.high,
    ),
    DemoNotificationType.general: AndroidNotificationChannel(
      'shopflow_general_v1',
      text.notificationGeneralChannel,
      description: text.notificationGeneralChannelDescription,
      importance: Importance.high,
    ),
    DemoNotificationType.account: AndroidNotificationChannel(
      'shopflow_account_v1',
      text.appAccountTitle,
      description: text.notificationAccountChannelDescription,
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
    for (final channel in _channels(await _strings).values) {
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
    final text = await _strings;
    if (_disposed) return;
    final channel = _channels(text)[notification.type];
    if (channel == null) {
      throw const FormatException('Unknown notification channel');
    }
    final private = notification.type == DemoNotificationType.account;
    // Private contents never leave the inbox. Even if OS cancellation fails,
    // a guest/other account only sees a generic sign-in prompt in the tray.
    final isDemoProduct =
        notification.type == DemoNotificationType.product &&
        notification.id.startsWith('demo-product-');
    final isDemoGeneral =
        notification.type == DemoNotificationType.general &&
        notification.id.startsWith('demo-general-');
    final title = isDemoProduct
        ? text.notificationDemoProductTitle
        : isDemoGeneral
        ? text.notificationDemoGeneralTitle
        : notification.title;
    final message = isDemoProduct
        ? text.notificationDemoProductMessage
        : isDemoGeneral
        ? text.notificationDemoGeneralMessage
        : notification.message;
    await _plugin.show(
      systemId,
      private ? text.notificationPrivateTitle : title,
      private ? text.notificationPrivateMessage : message,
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

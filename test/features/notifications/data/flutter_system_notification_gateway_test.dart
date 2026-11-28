import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shopflow/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/notifications/data/platform/flutter_system_notification_gateway.dart';
import 'package:shopflow/features/notifications/data/platform/notification_payload.dart';
import 'package:shopflow/features/notifications/data/sources/mock_notification_source.dart';
import 'package:shopflow/features/notifications/domain/entities/demo_notification.dart';
import 'package:shopflow/features/notifications/domain/entities/notification_tap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  String? launchPayload;
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    launchPayload = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getNotificationAppLaunchDetails') {
        return {
          'notificationLaunchedApp': launchPayload != null,
          if (launchPayload != null)
            'notificationResponse': {
              'notificationId': 1,
              'notificationResponseType': 0,
              'payload': launchPayload,
            },
        };
      }
      return true;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> tap(String payload) async {
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        MethodCall('didReceiveNotificationResponse', {
          'notificationId': 1,
          'notificationResponseType': 0,
          'payload': payload,
        }),
      ),
      (_) {},
    );
  }

  test(
    'Android initializes three channels, asks permission explicitly and protects account tray text',
    () async {
      final gateway = FlutterSystemNotificationGateway();
      addTearDown(gateway.dispose);
      expect(await gateway.initialize((_) {}), isNull);
      expect(
        calls.first.arguments,
        containsPair('defaultIcon', 'ic_stat_shopflow'),
      );
      expect(
        calls.where((c) => c.method == 'createNotificationChannel'),
        hasLength(3),
      );
      expect(
        calls.where((c) => c.method == 'requestNotificationsPermission'),
        isEmpty,
      );
      expect(await gateway.requestPermission(), isTrue);
      for (final type in DemoNotificationType.values) {
        final item = const MockNotificationSource().create(
          type,
          sequence: type.index + 1,
          receivedAt: DateTime.utc(2026),
          userId: 'alice',
        );
        await gateway.show(item);
        final args = Map<Object?, Object?>.from(calls.last.arguments as Map);
        expect(calls.last.method, 'show');
        expect(args['id'], type.index + 1);
        expect(
          parseNotificationPayload(args['payload'] as String),
          NotificationTap(
            id: item.id,
            ownerId: type == DemoNotificationType.account ? 'alice' : null,
          ),
        );
        if (type == DemoNotificationType.account) {
          expect(args['title'], isNot(item.title));
          expect(args['body'], isNot(item.message));
          expect(args['body'], 'برای مشاهده، وارد حساب مرتبط شوید.');
        } else {
          expect(args['body'], item.message);
        }
      }
      await gateway.cancel(3);
      expect(calls.last.method, 'cancel');
      expect(calls.last.arguments, containsPair('id', 3));
    },
  );

  test(
    'English channels and repeated demo deliveries use localized tray text',
    () async {
      final strings = await AppLocalizations.delegate.load(const Locale('en'));
      final gateway = FlutterSystemNotificationGateway(
        locale: const Locale('en'),
      );
      addTearDown(gateway.dispose);
      await gateway.initialize((_) {});
      final channelCalls = calls
          .where((call) => call.method == 'createNotificationChannel')
          .toList();
      expect(channelCalls, hasLength(3));
      expect(
        channelCalls.first.arguments,
        containsPair('name', strings.appCatalogTitle),
      );
      for (final type in [
        DemoNotificationType.product,
        DemoNotificationType.general,
      ]) {
        final item = const MockNotificationSource().create(
          type,
          sequence: 42 + type.index,
          receivedAt: DateTime.utc(2026),
        );
        await gateway.show(item);
        final args = Map<Object?, Object?>.from(calls.last.arguments as Map);
        expect(
          args['body'],
          type == DemoNotificationType.product
              ? strings.notificationDemoProductMessage
              : strings.notificationDemoGeneralMessage,
        );
      }
    },
  );

  test(
    'cold launch and warm taps parse once; invalid payload and disposed callbacks are ignored',
    () async {
      const initial = NotificationTap(id: 'demo-product-001');
      launchPayload = encodeNotificationPayload(initial);
      final received = <NotificationTap>[];
      final gateway = FlutterSystemNotificationGateway();
      expect(await gateway.initialize(received.add), initial);
      await tap(launchPayload ?? '');
      await tap('shopflow://profile');
      expect(received, isEmpty);
      const next = NotificationTap(id: 'demo-general-002');
      await tap(encodeNotificationPayload(next));
      await tap(encodeNotificationPayload(next));
      expect(received, [next]);
      gateway.dispose();
      await tap(encodeNotificationPayload(const NotificationTap(id: 'later')));
      expect(received, [next]);
    },
  );

  test(
    'iOS initialization defers permission and enables foreground presentation',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      final gateway = FlutterSystemNotificationGateway();
      addTearDown(gateway.dispose);
      await gateway.initialize((_) {});
      final args = Map<Object?, Object?>.from(calls.first.arguments as Map);
      expect(args['requestAlertPermission'], isFalse);
      expect(args['requestBadgePermission'], isFalse);
      expect(args['requestSoundPermission'], isFalse);
      expect(args['defaultPresentBanner'], isTrue);
      expect(args['defaultPresentList'], isTrue);
      expect(await gateway.requestPermission(), isTrue);
      expect(calls.last.method, 'requestPermissions');
      expect(calls.last.arguments, containsPair('alert', true));
    },
  );
}

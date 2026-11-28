import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import 'package:shopflow/features/notifications/data/sources/mock_notification_source.dart';
import 'package:shopflow/features/notifications/domain/entities/demo_notification.dart';
import 'package:shopflow/features/notifications/domain/entities/notification_tap.dart';
import 'package:shopflow/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:shopflow/features/notifications/presentation/cubit/notifications_state.dart';

import '../../account/auth_test_fixtures.dart';
import '../../../core/telemetry/telemetry_test_fixtures.dart'
    show RecordingAnalytics;
import '../notification_test_fixtures.dart';

void main() {
  late MemoryPreferences preferences;
  late SharedPreferencesNotificationRepository repository;
  late FakeSystemNotifications platform;
  late RecordingAnalytics analytics;
  late NotificationsCubit cubit;
  final time = DateTime.utc(2026, 11, 27);
  setUp(() async {
    preferences = MemoryPreferences();
    repository = SharedPreferencesNotificationRepository(
      preferences: preferences,
      now: () => time,
    );
    platform = FakeSystemNotifications();
    analytics = RecordingAnalytics();
    cubit = NotificationsCubit(
      repository: repository,
      platform: platform,
      analytics: Analytics(analytics),
    );
    await cubit.initialize((tap) {});
    await cubit.setUser(null);
  });
  tearDown(() async {
    await cubit.close();
  });

  test(
    'restore has no receipt events; all new types update unread and dispatch once',
    () async {
      expect(cubit.state.unreadCount, 0);
      expect(analytics.events, isEmpty);
      await cubit.deliver(DemoNotificationType.product);
      await cubit.deliver(DemoNotificationType.general);
      await cubit.setUser('alice');
      await cubit.deliver(DemoNotificationType.account);
      expect(cubit.state.unreadCount, 3);
      expect(
        platform.shown.map((n) => n.type).toSet(),
        DemoNotificationType.values.toSet(),
      );
      expect(analytics.events.map((e) => e.name), [
        'notification_received',
        'notification_received',
        'notification_received',
      ]);
      final item = cubit.state.items.first;
      await cubit.receive(item);
      await cubit.restore();
      expect(analytics.events, hasLength(3));
      expect(platform.shown, hasLength(3));
      final opened = await cubit.open(
        NotificationTap(id: item.id, ownerId: 'alice'),
      );
      expect(opened?.destination, item.destination);
      expect(cubit.state.unreadCount, 2);
      expect(analytics.events.last.name, 'notification_open');
      expect(analytics.events.last.parameters, {
        'notification_id': item.id,
        'notification_type': 'account',
      });
      await cubit.restore();
      expect(analytics.events, hasLength(4));
    },
  );

  test(
    'permission denial retains the inbox and does not attempt system display',
    () async {
      platform.permissionGranted = false;
      await cubit.deliver(DemoNotificationType.product);
      expect(cubit.state.items, hasLength(1));
      expect(cubit.state.platform, const NotificationPermissionDenied());
      expect(platform.shown, isEmpty);
      expect(analytics.events.single.name, 'notification_received');
      expect(
        await cubit.open(NotificationTap(id: cubit.state.items.single.id)),
        isNotNull,
      );
      expect(cubit.state.unreadCount, 0);
    },
  );

  test(
    'persistence failure emits no received event, while OS failure preserves successful receipt',
    () async {
      preferences.control.failedWritesRemaining = 1;
      await cubit.deliver(DemoNotificationType.general);
      expect(cubit.state.operation, isA<NotificationOperationFailure>());
      expect(analytics.events, isEmpty);
      expect(platform.shown, isEmpty);
      platform.failShow = true;
      await cubit.deliver(DemoNotificationType.general);
      expect(cubit.state.items, hasLength(1));
      expect(analytics.events.single.name, 'notification_received');
      expect(cubit.state.platform, isA<NotificationPlatformUnavailable>());
    },
  );

  test(
    'guest account delivery and forged or inaccessible taps cannot read private history or log opens',
    () async {
      await cubit.deliver(DemoNotificationType.account);
      expect(cubit.state.items, isEmpty);
      expect(cubit.state.operation, isA<NotificationOperationFailure>());
      final private = await repository.deliverDemo(
        DemoNotificationType.account,
        userId: 'alice',
      );
      expect(
        await cubit.open(NotificationTap(id: private.id, ownerId: 'alice')),
        isNull,
      );
      await cubit.setUser('bob');
      expect(
        await cubit.open(NotificationTap(id: private.id, ownerId: 'bob')),
        isNull,
      );
      expect(analytics.events, isEmpty);
      expect(cubit.state.items, isEmpty);
    },
  );

  test(
    'logout clears active private history immediately and cancels the tray without deleting storage',
    () async {
      await cubit.setUser('alice');
      await cubit.deliver(DemoNotificationType.account);
      final id = cubit.state.items.single.systemId;
      final logout = cubit.setUser(null);
      expect(cubit.state.items, isEmpty);
      await logout;
      expect(platform.cancelled, contains(id));
      expect((await repository.load('alice')), hasLength(1));
      expect(await repository.load(null), isEmpty);
    },
  );

  test(
    'logout while OS display is pending cannot republish private state; displayed item is cancelled',
    () async {
      await cubit.setUser('alice');
      platform.showGate = Completer<void>();
      final delivery = cubit.deliver(DemoNotificationType.account);
      await platform.showStarted.future;
      final logout = cubit.setUser(null);
      expect(cubit.state.items, isEmpty);
      platform.showGate?.complete();
      await delivery;
      await logout;
      expect(cubit.state.userId, isNull);
      expect(cubit.state.items, isEmpty);
      expect(platform.cancelled, contains(platform.shown.single.systemId));
    },
  );

  test('account change during tray dismissal invalidates an old tap', () async {
    await cubit.setUser('alice');
    await cubit.deliver(DemoNotificationType.account);
    final item = cubit.state.items.single;
    platform.cancelGate = Completer<void>();
    final opening = cubit.open(
      NotificationTap(id: item.id, ownerId: 'alice'),
    );
    await platform.cancelStarted.future;
    final logout = cubit.setUser(null);
    platform.cancelGate!.complete();

    expect(await opening, isNull);
    await logout;
    expect(cubit.state.userId, isNull);
    expect(cubit.state.items, isEmpty);
    expect(analytics.events.map((event) => event.name), [
      'notification_received',
    ]);
    expect((await repository.load('alice')).single.isRead, isTrue);
  });

  test(
    'simultaneous duplicates and taps serialize; analytics counts only persisted new receipts and interactions',
    () async {
      final item = const MockNotificationSource().create(
        DemoNotificationType.product,
        sequence: 12,
        receivedAt: time,
      );
      await Future.wait([cubit.receive(item), cubit.receive(item)]);
      expect(cubit.state.items, hasLength(1));
      expect(analytics.events, hasLength(1));
      final results = await Future.wait([
        cubit.open(NotificationTap(id: item.id)),
        cubit.open(NotificationTap(id: item.id)),
      ]);
      expect(results.whereType<DemoNotification>(), hasLength(1));
      expect(analytics.events.map((e) => e.name), [
        'notification_received',
        'notification_open',
      ]);
    },
  );
  test(
    'read persistence failure preserves unread state and records no explicit open until retry',
    () async {
      await cubit.deliver(DemoNotificationType.product);
      final tap = NotificationTap(id: cubit.state.items.single.id);
      preferences.control.failedWritesRemaining = 1;
      expect(await cubit.open(tap), isNull);
      expect(cubit.state.unreadCount, 1);
      expect(cubit.state.operation, isA<NotificationOperationFailure>());
      expect(analytics.events.map((e) => e.name), ['notification_received']);
      expect(await cubit.open(tap), isNotNull);
      expect(cubit.state.unreadCount, 0);
      expect(analytics.events.last.name, 'notification_open');
      expect(cubit.state.operation, const NotificationOperationIdle());
    },
  );

  test(
    'restore failure is explicit and retry does not replay receipt or system display',
    () async {
      await cubit.deliver(DemoNotificationType.general);
      preferences.control.failRead = true;
      await cubit.restore();
      expect(cubit.state.status, isA<NotificationsFailure>());
      expect(cubit.state.items, hasLength(1));
      preferences.control.failRead = false;
      await cubit.restore();
      expect(cubit.state.status, const NotificationsReady());
      expect(analytics.events, hasLength(1));
      expect(platform.shown, hasLength(1));
    },
  );

  test(
    'native initialization failure is isolated from a successful in-app delivery',
    () async {
      final unavailable = FakeSystemNotifications()..failInitialize = true;
      final other = NotificationsCubit(
        repository: repository,
        platform: unavailable,
      );
      await other.initialize((_) {});
      await other.setUser(null);
      await other.deliver(DemoNotificationType.product);
      expect(other.state.platform, isA<NotificationPlatformUnavailable>());
      expect(other.state.items, hasLength(1));
      expect(unavailable.shown, isEmpty);
      await other.close();
    },
  );

  test(
    'state equality includes read and ownership status, and lists remain immutable',
    () async {
      await cubit.deliver(DemoNotificationType.general);
      final snapshot = cubit.state;
      expect(snapshot.copyWith(), snapshot);
      expect(() => snapshot.items.clear(), throwsUnsupportedError);
      final read = snapshot.items.single.markRead();
      expect(snapshot.copyWith(items: [read]), isNot(snapshot));
      expect(
        snapshot.copyWith(platform: const NotificationPermissionDenied()),
        isNot(snapshot),
      );
      expect(
        NotificationsState(items: snapshot.items, userId: 'alice'),
        isNot(NotificationsState(items: snapshot.items)),
      );
    },
  );
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/navigation/app_destination.dart';
import 'package:shopflow/features/notifications/data/platform/notification_payload.dart';
import 'package:shopflow/features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import 'package:shopflow/features/notifications/data/sources/mock_notification_source.dart';
import 'package:shopflow/features/notifications/domain/entities/demo_notification.dart';
import 'package:shopflow/features/notifications/domain/entities/notification_tap.dart';

import '../../account/auth_test_fixtures.dart';

void main() {
  final time = DateTime.utc(2026, 11, 27, 12);
  late MemoryPreferences preferences;
  late SharedPreferencesNotificationRepository repository;
  setUp(() {
    preferences = MemoryPreferences();
    repository = SharedPreferencesNotificationRepository(
      preferences: preferences,
      now: () => time,
    );
  });

  test(
    'mock source is deterministic for its inputs, with the supplied actual receipt time',
    () {
      const source = MockNotificationSource();
      for (final type in DemoNotificationType.values) {
        final first = source.create(
          type,
          sequence: 12,
          receivedAt: time,
          userId: 'alice',
        );
        expect(
          source.create(type, sequence: 12, receivedAt: time, userId: 'alice'),
          first,
        );
        expect(first.timestamp, time);
        expect(first.systemId, 12);
        expect(first.isRead, isFalse);
      }
    },
  );

  test(
    'all types persist unique IDs; restart advances the sequence and restores read state',
    () async {
      final first = await repository.deliverDemo(DemoNotificationType.product);
      final general = await repository.deliverDemo(
        DemoNotificationType.general,
      );
      final account = await repository.deliverDemo(
        DemoNotificationType.account,
        userId: 'alice',
      );
      expect({first.id, general.id, account.id}, hasLength(3));
      expect(first.destination, const ProductDestination('liateam-p01-01'));
      expect(general.destination, const SectionDestination(AppSection.catalog));
      expect(account.destination, const SectionDestination(AppSection.profile));
      await repository.markRead(first.id, null);
      final restarted = SharedPreferencesNotificationRepository(
        preferences: preferences,
        now: () => time.add(const Duration(minutes: 1)),
      );
      final history = await restarted.load('alice');
      expect(history, hasLength(3));
      expect(history.where((n) => !n.isRead), hasLength(2));
      expect(history.singleWhere((n) => n.id == first.id).isRead, isTrue);
      final next = await restarted.deliverDemo(DemoNotificationType.product);
      expect(next.systemId, 4);
      expect(next.timestamp, time.add(const Duration(minutes: 1)));
      expect(() => history.clear(), throwsUnsupportedError);
    },
  );

  test(
    'parallel receipt of the same ID persists once, without consuming another OS identity',
    () async {
      final notification = const MockNotificationSource().create(
        DemoNotificationType.product,
        sequence: 10,
        receivedAt: time,
      );
      final results = await Future.wait([
        repository.receive(notification),
        repository.receive(notification),
      ]);
      expect(results, [true, false]);
      expect(await repository.load(null), [notification]);
      expect(
        (await repository.deliverDemo(DemoNotificationType.general)).systemId,
        11,
      );
    },
  );

  test(
    'private history and read access are isolated; logout only exposes public records',
    () async {
      final public = await repository.deliverDemo(DemoNotificationType.general);
      final alice = await repository.deliverDemo(
        DemoNotificationType.account,
        userId: 'alice',
      );
      final bob = await repository.deliverDemo(
        DemoNotificationType.account,
        userId: 'bob',
      );
      expect((await repository.load(null)).map((n) => n.id), [public.id]);
      expect((await repository.load('alice')).map((n) => n.id), [
        alice.id,
        public.id,
      ]);
      expect((await repository.load('bob')).map((n) => n.id), [
        bob.id,
        public.id,
      ]);
      await expectLater(repository.markRead(alice.id, 'bob'), throwsStateError);
      await expectLater(repository.markRead(alice.id, null), throwsStateError);
      expect(await repository.privateSystemIdsExcept(null), [
        alice.systemId,
        bob.systemId,
      ]);
      expect(await repository.privateSystemIdsExcept('alice'), [bob.systemId]);
      expect((await repository.load('alice')).first.isRead, isFalse);
    },
  );

  test(
    'invalid and failed persistence is reported and not silently replaced',
    () async {
      await expectLater(
        repository.deliverDemo(DemoNotificationType.account),
        throwsFormatException,
      );
      preferences.control.failedWritesRemaining = 1;
      await expectLater(
        repository.deliverDemo(DemoNotificationType.product),
        throwsStateError,
      );
      expect(await repository.load(null), isEmpty);
      preferences.values[SharedPreferencesNotificationRepository.storageKey] =
          jsonEncode({'version': 999});
      await expectLater(repository.load(null), throwsFormatException);
      expect(
        preferences.values[SharedPreferencesNotificationRepository.storageKey],
        jsonEncode({'version': 999}),
      );
    },
  );

  test(
    'payloads carry only identity/owner, reject malformed or injected routes',
    () {
      const tap = NotificationTap(id: 'demo-account-001', ownerId: 'alice');
      expect(parseNotificationPayload(encodeNotificationPayload(tap)), tap);
      expect(
        parseNotificationPayload(
          encodeNotificationPayload(
            const NotificationTap(id: 'demo-product-001'),
          ),
        ),
        const NotificationTap(id: 'demo-product-001'),
      );
      for (final payload in [
        null,
        '',
        '{',
        'shopflow://profile',
        '{"version":2,"id":"x"}',
        '{"version":1,"id":"x","route":"/profile"}',
        '{"version":1,"id":"x","owner":123}',
        '{"version":1,"id":""}',
      ]) {
        expect(parseNotificationPayload(payload), isNull, reason: '$payload');
      }
    },
  );
}

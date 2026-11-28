import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/navigation/app_link_parser.dart';
import '../../domain/entities/demo_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../sources/mock_notification_source.dart';

final class SharedPreferencesNotificationRepository
    implements NotificationRepository {
  SharedPreferencesNotificationRepository({
    SharedPreferencesAsync? preferences,
    DateTime Function()? now,
    MockNotificationSource source = const MockNotificationSource(),
  }) : _providedPreferences = preferences,
       _now = now ?? DateTime.now,
       _source = source;

  static const storageKey = 'shopflow.notifications.v1';
  final SharedPreferencesAsync? _providedPreferences;
  late final SharedPreferencesAsync _preferences =
      _providedPreferences ?? SharedPreferencesAsync();
  final DateTime Function() _now;
  final MockNotificationSource _source;
  Future<void> _pending = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

  Future<({int nextId, List<DemoNotification> items})> _read() async {
    final raw = await _preferences.getString(storageKey);
    if (raw == null) return (nextId: 1, items: <DemoNotification>[]);
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?> ||
        decoded['version'] != 1 ||
        decoded['nextId'] is! int ||
        decoded['items'] is! List<Object?>) {
      throw const FormatException('Invalid notification history');
    }
    final items = <DemoNotification>[];
    final ids = <String>{};
    final systemIds = <int>{};
    for (final value in decoded['items'] as List<Object?>) {
      final item = _decodeRecord(value);
      final id = item.id;
      final systemId = item.systemId!;
      if (!ids.add(id) || !systemIds.add(systemId)) {
        throw const FormatException('Duplicate notification identity');
      }
      items.add(item);
    }
    final nextId = decoded['nextId'] as int;
    if (nextId < 1 || systemIds.any((id) => id >= nextId)) {
      throw const FormatException('Invalid notification sequence');
    }
    return (nextId: nextId, items: items);
  }

  DemoNotification _decodeRecord(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const FormatException('Invalid notification record');
    }
    final id = value['id'];
    final type = value['type'];
    final title = value['title'];
    final message = value['message'];
    final timestamp = value['timestamp'];
    final route = value['route'];
    final owner = value['owner'];
    final systemId = value['systemId'];
    final isRead = value['isRead'];
    if (id is! String ||
        type is! String ||
        title is! String ||
        message is! String ||
        timestamp is! String ||
        route is! String ||
        (owner != null && owner is! String) ||
        systemId is! int ||
        isRead is! bool) {
      throw const FormatException('Invalid notification fields');
    }
    final kind = DemoNotificationType.values
        .where((kind) => kind.name == type)
        .firstOrNull;
    if (kind == null) {
      throw const FormatException('Unknown notification type');
    }
    final notification = DemoNotification(
      id: id,
      type: kind,
      title: title,
      message: message,
      timestamp: DateTime.parse(timestamp).toUtc(),
      destination: parseAppLink(route),
      recipientUserId: owner as String?,
      systemId: systemId,
      isRead: isRead,
    );
    notification.validateDelivery();
    return notification;
  }

  Future<void> _write(int nextId, List<DemoNotification> items) =>
      _preferences.setString(
        storageKey,
        jsonEncode({
          'version': 1,
          'nextId': nextId,
          'items': [
            for (final item in items)
              {
                'id': item.id,
                'type': item.type.name,
                'title': item.title,
                'message': item.message,
                'timestamp': item.timestamp.toUtc().toIso8601String(),
                'route': item.destination.routeName,
                'owner': item.recipientUserId,
                'systemId': item.systemId,
                'isRead': item.isRead,
              },
          ],
        }),
      );

  @override
  Future<List<DemoNotification>> load(String? userId) => _serialize(() async {
    final history = await _read();
    return List<DemoNotification>.unmodifiable(
      history.items.where((item) => item.isVisibleTo(userId)).toList().reversed,
    );
  });

  @override
  Future<DemoNotification> deliverDemo(
    DemoNotificationType type, {
    String? userId,
  }) => _serialize(() async {
    final history = await _read();
    final item = _source.create(
      type,
      sequence: history.nextId,
      receivedAt: _now(),
      userId: userId,
    );
    await _write(history.nextId + 1, [...history.items, item]);
    return item;
  });

  @override
  Future<bool> receive(DemoNotification notification) => _serialize(() async {
    notification.validateDelivery();
    final history = await _read();
    if (history.items.any((item) => item.id == notification.id)) return false;
    final systemId = notification.systemId;
    if (systemId == null ||
        history.items.any((item) => item.systemId == systemId)) {
      throw const FormatException('System notification identity collision');
    }
    await _write(systemId >= history.nextId ? systemId + 1 : history.nextId, [
      ...history.items,
      notification,
    ]);
    return true;
  });

  @override
  Future<void> markRead(String id, String? userId) => _serialize(() async {
    final history = await _read();
    final index = history.items.indexWhere(
      (item) => item.id == id && item.isVisibleTo(userId),
    );
    if (index < 0) throw StateError('Notification not accessible');
    if (history.items[index].isRead) return;
    final updated = List<DemoNotification>.of(history.items);
    updated[index] = updated[index].markRead();
    await _write(history.nextId, updated);
  });

  @override
  Future<List<int>> privateSystemIdsExcept(String? userId) =>
      _serialize(() async {
        final history = await _read();
        return [
          for (final item in history.items)
            if (item.type == DemoNotificationType.account &&
                item.recipientUserId != userId)
              if (item.systemId case final id?) id,
        ];
      });
}

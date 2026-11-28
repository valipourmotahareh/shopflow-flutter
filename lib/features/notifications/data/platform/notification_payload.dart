import 'dart:convert';

import '../../domain/entities/notification_tap.dart';

String encodeNotificationPayload(NotificationTap tap) => jsonEncode({
  'version': 1,
  'id': tap.id,
  if (tap.ownerId != null) 'owner': tap.ownerId,
});

NotificationTap? parseNotificationPayload(String? payload) {
  if (payload == null || payload.length > 1024) return null;
  try {
    final Object? data = jsonDecode(payload);
    if (data is! Map<String, Object?> ||
        data['version'] != 1 ||
        data.keys.any((key) => !{'version', 'id', 'owner'}.contains(key))) {
      return null;
    }
    final id = data['id'];
    final owner = data['owner'];
    bool valid(String value) =>
        value.isNotEmpty &&
        value.length <= 200 &&
        value.trim() == value &&
        !RegExp(r'[\x00-\x1f\x7f]').hasMatch(value);
    if (id is! String ||
        !valid(id) ||
        (owner != null && (owner is! String || !valid(owner)))) {
      return null;
    }
    return NotificationTap(id: id, ownerId: owner as String?);
  } on FormatException {
    return null;
  }
}

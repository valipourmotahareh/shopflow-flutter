import 'package:flutter/material.dart';

import '../../../../core/localization/localizations_context.dart';
import '../../domain/entities/demo_notification.dart';

class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final DemoNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: ValueKey(notification.id),
      margin: EdgeInsets.zero,
      color: notification.isRead
          ? colors.surface
          : colors.surfaceContainerLow,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(switch (notification.type) {
          DemoNotificationType.product =>
            Icons.inventory_2_outlined,
          DemoNotificationType.general =>
            Icons.campaign_outlined,
          DemoNotificationType.account =>
            Icons.person_outline,
        }),
        trailing: notification.isRead
            ? Icon(
                Icons.done,
                semanticLabel:
                    context.l10n.notificationRead,
              )
            : Icon(
                Icons.circle,
                size: 12,
                color: colors.primary,
                semanticLabel:
                    context.l10n.notificationUnread,
              ),
        title: Text(
          notification.title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(
                fontWeight: notification.isRead
                    ? FontWeight.w500
                    : FontWeight.w700,
              ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text(notification.message),
            const SizedBox(height: 8),
            Text(
              _formatTimestamp(notification.timestamp),
              style: Theme.of(
                context,
              ).textTheme.labelSmall,
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

String _formatTimestamp(DateTime timestamp) {
  final date = timestamp.toLocal();
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${date.year}/${twoDigits(date.month)}/${twoDigits(date.day)} — ${twoDigits(date.hour)}:${twoDigits(date.minute)}';
}

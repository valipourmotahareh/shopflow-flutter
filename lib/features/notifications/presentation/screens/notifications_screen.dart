import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../account/presentation/cubit/auth_cubit.dart';

import '../../../../core/navigation/app_destination.dart';
import '../../../../core/telemetry/analytics.dart';
import '../../domain/entities/demo_notification.dart';

class NotificationsScreen extends StatelessWidget {
  NotificationsScreen({
    super.key,
    required List<DemoNotification> notifications,
    this.analytics = const Analytics(),
  }) : notifications = List<DemoNotification>.unmodifiable(notifications);

  final List<DemoNotification> notifications;
  final Analytics analytics;

  void _open(BuildContext context, DemoNotification notification) {
    final userId = context.read<AuthCubit?>()?.state.user?.id;
    if (!notification.isVisibleTo(userId)) return;
    final navigation = AppNavigation.maybeOf(context);
    if (navigation != null) {
      navigation.open(notification.destination);
    } else if (notification.destination ==
        const SectionDestination(AppSection.catalog)) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.of(context).pushNamed(notification.destination.routeName);
    }
    analytics.track(
      AnalyticsEvent.notificationOpen,
      parameters: {
        'notification_id': notification.id,
        'notification_type': notification.type.name,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthCubit?>()?.state.user?.id;
    final visible = notifications
        .where((n) => n.isVisibleTo(userId))
        .toList(growable: false);
    return _inbox(context, visible);
  }

  Widget _inbox(
    BuildContext context,
    List<DemoNotification> notifications,
  ) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('اعلان‌های نمایشی')),
      body: SafeArea(
        top: false,
        child: notifications.isEmpty
            ? const Center(child: Text('اعلانی برای نمایش وجود ندارد.'))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: OutlinedButton.icon(
                      key: const ValueKey('notification-preview'),
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('نمایش اعلان نمونه'),
                      onPressed: () {
                        final notification = notifications.first;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${notification.title}\n${notification.message}',
                            ),
                            action: SnackBarAction(
                              label: 'مشاهده',
                              onPressed: () => _open(context, notification),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: notifications.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final notification = notifications[index];
                        return Card(
                          key: ValueKey(notification.id),
                          margin: EdgeInsets.zero,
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
                            title: Text(notification.title),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 8),
                                Text(notification.message),
                                const SizedBox(height: 12),
                                Text(
                                  _formatTimestamp(notification.timestamp),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                            onTap: () => _open(context, notification),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    ),
  );
}

String _formatTimestamp(DateTime timestamp) {
  final date = timestamp.toLocal();
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${date.year}/${twoDigits(date.month)}/${twoDigits(date.day)} — ${twoDigits(date.hour)}:${twoDigits(date.minute)}';
}

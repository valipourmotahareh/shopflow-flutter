import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/notification_text.dart';
import '../../../../core/localization/app_text.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../domain/entities/demo_notification.dart';
import '../../domain/entities/notification_tap.dart';
import '../cubit/notifications_cubit.dart';
import '../cubit/notifications_state.dart';
import '../widgets/notification_demo_controls.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(
    BuildContext context,
    DemoNotification notification,
  ) async {
    final navigation = AppNavigation.maybeOf(context);
    final tap = NotificationTap(
      id: notification.id,
      ownerId: notification.recipientUserId,
    );
    if (navigation?.openNotification case final open?) {
      await open(tap);
    } else {
      final item = await context.read<NotificationsCubit>().open(tap);
      if (item != null && context.mounted) {
        if (navigation != null) {
          await navigation.open(item.destination);
        } else {
          await Navigator.of(context).pushNamed(item.destination.routeName);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text(NotificationText.inboxTitle),
        actions: [
          IconButton(
            key: const ValueKey('notification-demo-controls'),
            tooltip: NotificationText.demoControls,
            icon: const Icon(Icons.science_outlined),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (_) => BlocProvider.value(
                value: context.read<NotificationsCubit>(),
                child: const Directionality(
                  textDirection: TextDirection.rtl,
                  child: NotificationDemoControls(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<NotificationsCubit, NotificationsState>(
          builder: (context, state) {
            final cubit = context.read<NotificationsCubit>();
            if ((state.status is NotificationsInitial ||
                    state.status is NotificationsLoading) &&
                state.items.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: NotificationText.restoring,
                ),
              );
            }
            return Column(
              children: [
                if (state.status case NotificationsFailure(:final message))
                  MaterialBanner(
                    content: Text(message),
                    actions: [
                      TextButton(
                        onPressed: cubit.restore,
                        child: const Text(AppText.retry),
                      ),
                    ],
                  ),
                if (state.operation case NotificationOperationFailure(
                  :final message,
                ))
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (state.platform is NotificationPermissionDenied)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      NotificationText.permissionHint,
                    ),
                  ),
                if (state.platform case NotificationPlatformUnavailable(
                  :final message,
                ))
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(message),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      NotificationText.summary(state.items.length, state.unreadCount),
                      key: const ValueKey('notification-unread-count'),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
                Expanded(
                  child: state.items.isEmpty
                      ? const Center(
                          child: Text(NotificationText.empty),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: state.items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final notification = state.items[index];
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
                                    ? const Icon(
                                        Icons.done,
                                        semanticLabel: NotificationText.read,
                                      )
                                    : Icon(
                                        Icons.circle,
                                        size: 12,
                                        color: colors.primary,
                                        semanticLabel: NotificationText.unread,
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
                                onTap: () => _open(context, notification),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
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

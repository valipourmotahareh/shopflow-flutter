import '../../../../core/localization/localized_message.dart';
import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/navigation/app_navigation.dart';
import '../../domain/entities/demo_notification.dart';
import '../../domain/entities/notification_tap.dart';
import '../cubit/notifications_cubit.dart';
import '../cubit/notifications_state.dart';
import '../widgets/notification_card.dart';
import '../widgets/notification_demo_controls.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(
    BuildContext context,
    DemoNotification notification,
  ) async {
    final navigation = AppNavigation.of(context);
    final open = navigation.openNotification;
    if (open == null) {
      throw StateError('Notification navigation is not configured.');
    }
    await open(
      NotificationTap(
        id: notification.id,
        ownerId: notification.recipientUserId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: Directionality.of(context),
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.notificationInboxTitle),
        actions: [
          IconButton(
            key: const ValueKey('notification-demo-controls'),
            tooltip: context.l10n.notificationDemoControls,
            icon: const Icon(Icons.science_outlined),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (_) => BlocProvider.value(
                value: context.read<NotificationsCubit>(),
                child: Directionality(
                  textDirection: Directionality.of(context),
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
              return Center(
                child: CircularProgressIndicator(
                  semanticsLabel: context.l10n.notificationRestoring,
                ),
              );
            }
            return Column(
              children: [
                if (state.status case NotificationsFailure(:final code))
                  MaterialBanner(
                    content: Text(localizeMessage(context.l10n, code)),
                    actions: [
                      TextButton(
                        onPressed: cubit.restore,
                        child: Text(context.l10n.appRetry),
                      ),
                    ],
                  ),
                if (state.operation case NotificationOperationFailure(
                  :final code,
                ))
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      localizeMessage(context.l10n, code),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (state.platform is NotificationPermissionDenied)
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(context.l10n.notificationPermissionHint),
                  ),
                if (state.platform case NotificationPlatformUnavailable(
                  :final code,
                ))
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(localizeMessage(context.l10n, code)),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      context.l10n.notificationSummary(
                        state.items.length,
                        state.unreadCount,
                      ),
                      key: const ValueKey('notification-unread-count'),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
                Expanded(
                  child: state.items.isEmpty
                      ? Center(child: Text(context.l10n.notificationEmpty))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: state.items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final notification = state.items[index];
                            return NotificationCard(
                              notification: notification,
                              onTap: () => _open(context, notification),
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

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/notification_text.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../domain/entities/demo_notification.dart';
import '../cubit/notifications_cubit.dart';
import '../cubit/notifications_state.dart';

class NotificationDemoControls extends StatelessWidget {
  const NotificationDemoControls({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          final busy = state.operation is NotificationOperationLoading;
          final cubit = context.read<NotificationsCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                NotificationText.demoControls,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                NotificationText.demoHint,
              ),
              const SizedBox(height: 16),
              for (final type in DemoNotificationType.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    key: ValueKey('deliver-${type.name}'),
                    onPressed:
                        busy ||
                            (type == DemoNotificationType.account &&
                                state.userId == null)
                        ? null
                        : () => cubit.deliver(type),
                    icon: Icon(switch (type) {
                      DemoNotificationType.product =>
                        Icons.inventory_2_outlined,
                      DemoNotificationType.general => Icons.campaign_outlined,
                      DemoNotificationType.account => Icons.person_outline,
                    }),
                    label: Text(switch (type) {
                      DemoNotificationType.product => NotificationText.sendProduct,
                      DemoNotificationType.general => NotificationText.sendGeneral,
                      DemoNotificationType.account => NotificationText.sendAccount,
                    }),
                  ),
                ),
              if (state.userId == null)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => AppNavigation.maybeOf(context)?.authenticate(),
                  child: const Text(NotificationText.accountSignIn),
                ),
              TextButton.icon(
                key: const ValueKey('notification-permission'),
                onPressed: busy ? null : cubit.requestPermission,
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text(NotificationText.requestPermission),
              ),
              if (busy) const LinearProgressIndicator(),
              if (state.operation case NotificationOperationFailure(
                :final message,
              ))
                Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (state.operation case NotificationOperationSuccess(
                :final message,
              ))
                Text(message),
            ],
          );
        },
      ),
    ),
  );
}

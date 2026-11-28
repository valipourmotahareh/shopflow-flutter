import '../../../../core/localization/localizations_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/notifications_cubit.dart';
import '../cubit/notifications_state.dart';

class NotificationInboxButton extends StatelessWidget {
  const NotificationInboxButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NotificationsCubit?>();
    if (cubit == null) return _button(context, 0);
    return BlocSelector<NotificationsCubit, NotificationsState, int>(
      bloc: cubit,
      selector: (state) => state.unreadCount,
      builder: (context, count) => _button(context, count),
    );
  }

  Widget _button(BuildContext context, int count) => IconButton(
    key: const ValueKey('notifications-access'),
    tooltip: count == 0
        ? context.l10n.notificationInbox
        : context.l10n.notificationUnreadCount(count),
    onPressed: onPressed,
    icon: Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      child: const Icon(Icons.notifications_outlined),
    ),
  );
}

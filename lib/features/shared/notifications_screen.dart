import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  IconData _icon(String type) {
    switch (type) {
      case 'request':
        return Icons.inbox;
      case 'accepted':
        return Icons.check_circle_outline;
      case 'received':
        return Icons.volunteer_activism;
      case 'removal':
        return Icons.report_gmailerrorred;
      default:
        return Icons.notifications_none;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(ref.t('Notifications')),
        actions: [
          TextButton(
            onPressed: () => ref.read(repoProvider).markAllNotificationsRead(),
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: items.body((list) {
        if (list.isEmpty) return const EmptyState('No notifications yet', icon: Icons.notifications_none);
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final AppNotification n = list[i];
            return AppCard(
              color: n.isRead ? Colors.white : AppColors.orange.withOpacity(.08),
              onTap: () => ref.read(repoProvider).markNotificationRead(n.id),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(backgroundColor: AppColors.orange.withOpacity(.15), child: Icon(_icon(n.type), color: AppColors.orange)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (n.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(n.body, style: const TextStyle(color: AppColors.textGrey))),
                    const SizedBox(height: 4),
                    Text(timeAgo(n.createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                  ]),
                ),
                if (!n.isRead) const Icon(Icons.circle, size: 10, color: AppColors.orange),
              ]),
            );
          },
        );
      }),
    );
  }
}

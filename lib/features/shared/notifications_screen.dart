import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'food_card.dart';
import 'notification_links.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, AppNotification n) async {
    final repo = ref.read(repoProvider);
    await runAction(context, () async {
      if (!n.isRead) await repo.markNotificationRead(n.id);
      PickupRequest? request;
      if (n.refType == 'request' && n.refId != null) request = await repo.request(n.refId!).first;
      final route = notificationRoute(n, repo.uid, request: request);
      if (route != null && context.mounted) context.push(route);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsProvider);
    return AppPage(
      title: ref.t('Notifications'),
      actions: [
        IconButton(
          tooltip: 'Mark all as read'.tr,
          onPressed: () => runAction(context, ref.read(repoProvider).markAllNotificationsRead),
          icon: const Icon(Icons.done_all),
        ),
      ],
      body: async.body((list) {
        if (list.isEmpty) return EmptyState('No notifications yet'.tr, icon: Icons.notifications_none);
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (_, i) => _Tile(list[i], onTap: () => _open(context, ref, list[i])),
        );
      }),
    );
  }
}

class _Tile extends ConsumerWidget {
  const _Tile(this.n, {required this.onTap});
  final AppNotification n;
  final VoidCallback onTap;

  static const _icons = {
    'request': Icons.inbox,
    'accepted': Icons.check_circle_outline,
    'received': Icons.volunteer_activism,
    'chat': Icons.chat_bubble_outline,
    'call': Icons.call_outlined,
    'group': Icons.groups_outlined,
    'removal': Icons.gpp_bad_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // food photo for anything that points at a pickup
    String? photo;
    final isPickup = n.refId != null && (n.refType == 'request' || n.refType == 'chat');
    if (isPickup) {
      final foodId = ref.watch(requestProvider(n.refId!)).valueOrNull?.foodId;
      if (foodId != null) photo = ref.watch(foodProvider(foodId)).valueOrNull?.imageUrl;
    }
    return AppCard(
      color: n.isRead ? Colors.white : AppColors.orange.withValues(alpha: .09),
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        photo != null ? FoodThumb(photo, size: 48) : Icon(_icons[n.type] ?? Icons.info_outline, color: AppColors.orange),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(trNotification(n.title), style: const TextStyle(fontWeight: FontWeight.w700)),
            if (n.body.isNotEmpty) Text(trNotification(n.body)),
            Text(timeAgo(n.createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
          ]),
        ),
      ]),
    );
  }
}

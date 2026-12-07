import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../chat/chat_button.dart';
import 'food_card.dart';
import 'notification_links.dart';

class RequestRow extends ConsumerWidget {
  const RequestRow(this.r, {super.key});
  final PickupRequest r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myId = ref.read(repoProvider).uid;
    final food = ref.watch(foodProvider(r.foodId)).valueOrNull;
    final donor = r.donorId == myId;
    final text = r.isAccepted
        ? (donor ? 'Pickup in progress - tap to follow' : 'Accepted - tap to track')
        : (donor ? 'New request - tap to review' : 'Waiting for donor…');
    return AppCard(
      color: AppColors.orange.withValues(alpha: .1),
      onTap: () => context.push(requestRoute(r, myId)),
      child: Row(children: [
        FoodThumb(food?.imageUrl),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(donor ? '${r.mealName} → ${r.receiverName}' : r.mealName, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(text.tr, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
          ]),
        ),
        if (r.isAccepted) ChatButton(r.id),
        const Icon(Icons.chevron_right),
      ]),
    );
  }
}

/// The current user's live requests (shown on home and Receive).
class ActivePickups extends ConsumerWidget {
  const ActivePickups({super.key, required this.isDonor});
  final bool isDonor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(isDonor ? donorRequestsProvider : receiverRequestsProvider).valueOrNull ?? const <PickupRequest>[];
    final active = all.where((r) => r.isActive).toList();
    if (active.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Active pickups'.tr),
      for (final r in active) RequestRow(r),
    ]);
  }
}

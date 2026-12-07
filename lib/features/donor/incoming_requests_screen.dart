import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Donor sees requests, has 2 minutes to accept before they expire.
class IncomingRequestsScreen extends ConsumerWidget {
  const IncomingRequestsScreen({super.key});

  Future<void> _accept(BuildContext context, WidgetRef ref, PickupRequest r) async {
    try {
      await ref.read(repoProvider).acceptRequest(r);
      if (context.mounted) context.push('/tracking/${r.id}');
    } catch (e) {
      if (context.mounted) toast(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reqs = ref.watch(donorRequestsProvider);
    return Scaffold(
      appBar: orangeAppBar(ref.t('Incoming Requests')),
      body: reqs.body((all) {
        final pending = all.where((r) => r.isLivePending).toList()..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
        final active = all.where((r) => r.status == 'accepted').toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          Center(
            child: pending.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(children: [
                      Icon(Icons.hourglass_empty, size: 70, color: AppColors.orange.withOpacity(.5)),
                      const SizedBox(height: 8),
                      Text(ref.t('No requests yet'), style: const TextStyle(color: AppColors.textGrey)),
                    ]),
                  )
                : CountdownRing(
                    key: ValueKey(pending.first.id),
                    expiresAt: pending.first.expiresAt,
                    totalSeconds: AppConfig.requestTimeoutSeconds,
                    onExpire: () => ref.read(repoProvider).closeRequest(pending.first, 'expired'),
                  ),
          ),
          const SizedBox(height: 16),
          for (final r in pending)
            AppCard(
              child: Column(children: [
                Row(children: [
                  Avatar(name: r.receiverName, radius: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.receiverName, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('🍽 ${r.mealName}', style: const TextStyle(color: AppColors.orange, fontSize: 12)),
                      if (r.receiverAddress.isNotEmpty)
                        Text(r.receiverAddress, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                      Text('Pickup: ${r.pickupMethod}', style: const TextStyle(color: AppColors.green, fontSize: 11)),
                    ]),
                  ),
                  Text(timeAgo(r.createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
                      onPressed: () => ref.read(repoProvider).closeRequest(r, 'rejected'),
                      child: Text(ref.t('Decline')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white),
                      onPressed: () => _accept(context, ref, r),
                      child: Text(ref.t('Accept')),
                    ),
                  ),
                ]),
              ]),
            ),
          if (active.isNotEmpty) ...[
            const SectionTitle('Accepted - in progress'),
            for (final r in active)
              AppCard(
                onTap: () => context.push('/tracking/${r.id}'),
                child: Row(children: [
                  const Icon(Icons.local_shipping_outlined, color: AppColors.blue),
                  const SizedBox(width: 12),
                  Expanded(child: Text('${r.mealName} → ${r.receiverName}', style: const TextStyle(fontWeight: FontWeight.w600))),
                  const Icon(Icons.chevron_right),
                ]),
              ),
          ],
        ]);
      }),
    );
  }
}

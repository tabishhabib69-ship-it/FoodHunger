import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../shared/food_card.dart';
import '../shared/tracking_map.dart';

/// The donor has 2 minutes to look at a request and accept or decline it.
class ReviewRequestScreen extends ConsumerStatefulWidget {
  const ReviewRequestScreen({super.key, required this.requestId});
  final String requestId;
  @override
  ConsumerState<ReviewRequestScreen> createState() => _ReviewRequestScreenState();
}

class _ReviewRequestScreenState extends ConsumerState<ReviewRequestScreen> {
  bool _busy = false;

  Future<void> _respond(bool accept) async {
    String? reason;
    if (!accept) {
      reason = await textDialog(context, 'Reason for declining (optional)'.tr);
      if (reason == null || !mounted) return;
    }
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => ref.read(repoProvider).respondRequest(widget.requestId, accept, (reason ?? '').isEmpty ? null : reason),
      done: accept ? 'Request accepted'.tr : 'Request declined'.tr,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      accept ? context.pushReplacement('/tracking/${widget.requestId}') : goBack(context, '/incoming-requests');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(requestProvider(widget.requestId));
    return AppPage(
      title: ref.t('Review request'),
      fallback: '/incoming-requests',
      orange: true,
      body: async.body((r) {
        if (r == null) return EmptyState('Request not found'.tr);
        final food = ref.watch(foodProvider(r.foodId)).valueOrNull;
        final contact = ref.watch(contactProvider(r.id)).valueOrNull;
        final live = r.isLivePending;
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (live)
            Center(
              child: CountdownRing(
                key: ValueKey(r.id),
                expiresAt: r.expiresAt,
                totalSeconds: AppConfig.requestTimeoutSeconds,
                size: 130,
                onExpire: () => ref.read(repoProvider).expireRequest(r.id).catchError((_) {}),
              ),
            )
          else
            Center(child: StatusChip(r.isPending ? 'expired' : r.status)),
          const SizedBox(height: 16),
          if (food != null) FoodCard(food, onTap: () => context.push('/donation/${food.id}')),
          const SizedBox(height: 12),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Avatar(url: contact?.avatarUrl, name: r.receiverName, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.receiverName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      contact?.rating == null
                          ? 'No ratings yet'.tr
                          : '★ {r} ({n} ratings)'.trf({'r': contact!.rating!.toStringAsFixed(1), 'n': contact.ratingCount}),
                      style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
                    ),
                    Text(contact?.phone ?? 'Phone is shown after you accept'.tr,
                        style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                  ]),
                ),
              ]),
              if (r.distance != null) InfoRow(Icons.near_me_outlined, 'Distance'.tr, fmtKm(r.distance!)),
              if (r.receiverAddress.isNotEmpty) InfoRow(Icons.location_on_outlined, 'Area'.tr, r.receiverAddress),
            ]),
          ),
          if (food != null && food.hasLocation)
            SizedBox(
              height: 220,
              child: TrackingMap(
                pickup: (food.donorLat!, food.donorLng!),
                receiver: r.hasReceiverLocation ? (r.receiverLat!, r.receiverLng!) : null,
              ),
            ),
          const SizedBox(height: 16),
          if (live)
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(52)),
                  onPressed: _busy ? null : () => _respond(false),
                  child: Text(ref.t('Decline')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: PrimaryButton(label: ref.t('Accept'), loading: _busy, onPressed: () => _respond(true))),
            ])
          else if (r.isAccepted)
            PrimaryButton(label: 'Follow pickup'.tr, onPressed: () => context.pushReplacement('/tracking/${r.id}')),
        ]);
      }),
    );
  }
}

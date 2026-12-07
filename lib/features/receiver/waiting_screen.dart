import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/food_card.dart';

/// Receiver waits (2 minutes) for the donor to answer.
class WaitingScreen extends ConsumerWidget {
  const WaitingScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<PickupRequest?>>(requestProvider(requestId), (prev, next) {
      if (next.valueOrNull?.isAccepted == true && prev?.valueOrNull?.isAccepted != true) {
        toast(context, '${'Your request has been accepted!'.tr} 🎉');
        context.pushReplacement('/receiver-spot/$requestId');
      }
    });

    final async = ref.watch(requestProvider(requestId));
    return AppPage(
      title: ref.t('Your request'),
      body: async.body((r) {
        if (r == null) return EmptyState('Request not found'.tr);
        if (r.isAccepted) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: PrimaryButton(
                label: 'Your request has been accepted!'.tr,
                onPressed: () => context.pushReplacement(r.receiverConfirmed ? '/live-tracking/${r.id}' : '/receiver-spot/${r.id}'),
              ),
            ),
          );
        }
        final food = ref.watch(foodProvider(r.foodId)).valueOrNull;
        final failed = r.isClosed || (r.isPending && !r.isLivePending);

        return ListView(padding: const EdgeInsets.all(24), children: [
          if (food != null) Center(child: FoodThumb(food.imageUrl, size: 96)),
          const SizedBox(height: 8),
          Text(r.mealName, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (failed) ...[
            const Icon(Icons.cancel_outlined, size: 72, color: AppColors.red),
            const SizedBox(height: 12),
            Text(
              switch (r.status) {
                'rejected' => 'The donor declined your request'.tr,
                'cancelled' => 'This request was cancelled'.tr,
                _ => 'The request expired before the donor answered'.tr,
              },
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if ((r.declineReason ?? r.cancelReason ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Reason: {reason}'.trf({'reason': r.declineReason ?? r.cancelReason!}), textAlign: TextAlign.center),
              ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Back to home'.tr, onPressed: () => context.go('/home')),
          ] else ...[
            Text(ref.t('Waiting for donor to accept your request'),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('You will be notified automatically.'.tr, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey)),
            const SizedBox(height: 24),
            Center(
              child: CountdownRing(
                key: ValueKey(r.id),
                expiresAt: r.expiresAt,
                totalSeconds: AppConfig.requestTimeoutSeconds,
                size: 130,
                onExpire: () => ref.read(repoProvider).expireRequest(r.id).catchError((_) {}),
              ),
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
              onPressed: () async {
                final ok = await runAction(context, () => ref.read(repoProvider).cancelRequest(r.id));
                if (ok && context.mounted) context.go('/home');
              },
              child: Text('Cancel request'.tr),
            ),
          ],
        ]);
      }),
    );
  }
}

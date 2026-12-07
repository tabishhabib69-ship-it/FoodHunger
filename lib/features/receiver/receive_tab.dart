import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// "Receive" tab: all available food + my active requests.
class ReceiveTab extends ConsumerWidget {
  const ReceiveTab({super.key});

  void _resume(BuildContext context, PickupRequest r) {
    if (r.status == 'pending') {
      context.push('/waiting/${r.id}');
    } else if (!r.receiverConfirmed) {
      context.push('/receiver-spot/${r.id}');
    } else {
      context.push('/live-tracking/${r.id}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(availableFoodsProvider);
    final myReqs = ref.watch(receiverRequestsProvider).valueOrNull ?? [];
    final active = myReqs.where((r) => r.isActive).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(ref.t('Receive')), automaticallyImplyLeading: false),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
        if (active.isNotEmpty) ...[
          const SectionTitle('My active requests'),
          for (final r in active)
            AppCard(
              color: AppColors.orange.withOpacity(.1),
              onTap: () => _resume(context, r),
              child: Row(children: [
                const Icon(Icons.local_shipping_outlined, color: AppColors.orange),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.mealName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(r.status == 'pending' ? 'Waiting for donor…' : 'Accepted - tap to track', style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                  ]),
                ),
                const Icon(Icons.chevron_right),
              ]),
            ),
        ],
        SectionTitle(ref.t('Active Donations')),
        foods.when(
          loading: () => const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
          error: (e, _) => Text(errText(e)),
          data: (list) {
            if (list.isEmpty) return const EmptyState('No food available right now.\nCheck back soon!', icon: Icons.restaurant);
            return Column(children: [for (final f in list) _FoodCard(f)]);
          },
        ),
      ]),
    );
  }
}

class _FoodCard extends StatelessWidget {
  const _FoodCard(this.f);
  final FoodPost f;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push('/donation/${f.id}'),
      child: Row(children: [
        ClipRRect(
          borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(16)),
          child: f.imageUrl != null
              ? Image.network(f.imageUrl!, width: 100, height: 100, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _ph())
              : _ph(),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.mealName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text('${f.quantity} packs • ${f.category} • ${f.mealType}', style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
              const SizedBox(height: 4),
              Text('By ${f.donorName}', style: const TextStyle(fontSize: 12)),
              if ((f.donorAddress ?? '').isNotEmpty)
                Text(f.donorAddress!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
              Text('Expires ${fmtTime(f.expiryTime)}', style: const TextStyle(color: AppColors.red, fontSize: 11)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _ph() => Container(width: 100, height: 100, color: AppColors.orange.withOpacity(.15), child: const Icon(Icons.restaurant, color: AppColors.orange, size: 36));
}

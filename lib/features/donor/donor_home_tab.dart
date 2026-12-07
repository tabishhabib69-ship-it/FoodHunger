import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../shared/greeting_header.dart';
import 'food_tile.dart';

class DonorHomeTab extends ConsumerWidget {
  const DonorHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(myFoodsProvider);
    final requests = ref.watch(donorRequestsProvider).valueOrNull ?? [];
    final pendingCount = requests.where((r) => r.isLivePending).length;

    Widget action(IconData icon, String label, VoidCallback onTap, {int badge = 0}) => Expanded(
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
            child: Column(children: [
              Badge(
                label: Text('$badge'),
                isLabelVisible: badge > 0,
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.orange.withOpacity(.15),
                  child: Icon(icon, color: AppColors.orange),
                ),
              ),
              const SizedBox(height: 10),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
          ),
        );

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const GreetingHeader(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            Row(children: [
              action(Icons.inbox, ref.t('Incoming Requests'), () => context.push('/incoming-requests'), badge: pendingCount),
              const SizedBox(width: 12),
              action(Icons.volunteer_activism, ref.t('My Donations'), () => context.push('/my-donations')),
            ]),
            Row(children: [
              action(Icons.timer_off_outlined, ref.t('Expired Food'), () => context.push('/expired-food')),
              const SizedBox(width: 12),
              action(Icons.lightbulb_outline, ref.t('Awareness & Advocacy'), () => context.push('/awareness')),
            ]),
            SectionTitle('Recent donations',
                trailing: TextButton(onPressed: () => context.push('/my-donations'), child: const Text('See all'))),
            foods.when(
              loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
              error: (e, _) => Text(errText(e)),
              data: (list) {
                if (list.isEmpty) return const EmptyState('No donations yet.\nTap Donate to post your first meal.', icon: Icons.restaurant);
                return Column(children: [for (final f in list.take(5)) FoodTile(f)]);
              },
            ),
          ]),
        ),
      ],
    );
  }
}

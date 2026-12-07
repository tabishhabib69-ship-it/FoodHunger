import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../shared/active_pickups.dart';
import '../shared/food_card.dart';
import '../shared/greeting_header.dart';

class DonorHomeTab extends ConsumerWidget {
  const DonorHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(myFoodsProvider);
    final requests = ref.watch(donorRequestsProvider).valueOrNull ?? [];
    final pendingCount = requests.where((r) => r.isLivePending).length;

    Widget action(IconData icon, String label, VoidCallback onTap, {int badge = 0}) => AppCard(
          margin: EdgeInsets.zero,
          onTap: onTap,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(children: [
            Badge(
              label: Text('$badge'),
              isLabelVisible: badge > 0,
              child: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.orange.withValues(alpha: .15),
                child: Icon(icon, color: AppColors.orange),
              ),
            ),
            const SizedBox(height: 10),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
        );

    final actions = [
      action(Icons.inbox, ref.t('Incoming Requests'), () => context.push('/incoming-requests'), badge: pendingCount),
      action(Icons.volunteer_activism, ref.t('My Donations'), () => context.push('/my-donations')),
      action(Icons.timer_off_outlined, ref.t('Expired Food'), () => context.push('/expired-food')),
      action(Icons.lightbulb_outline, ref.t('Awareness & Advocacy'), () => context.push('/awareness')),
    ];

    return ContentBox(
      maxWidth: Responsive.listWidth,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const GreetingHeader(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth >= 560 ? 4 : 2;
              final w = ((c.maxWidth - 12 * (cols - 1)) / cols).floorToDouble();
              return Wrap(spacing: 12, runSpacing: 12, children: [for (final a in actions) SizedBox(width: w, child: a)]);
            }),
            const ActivePickups(isDonor: true),
            SectionTitle(ref.t('Recent donations'),
                trailing: TextButton(onPressed: () => context.push('/my-donations'), child: Text(ref.t('See all')))),
            foods.when(
              loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
              error: (e, _) => Text(errText(e)),
              data: (list) {
                if (list.isEmpty) return EmptyState('No donations yet.\nTap Donate to post your first meal.'.tr, icon: Icons.restaurant);
                return CardGrid(children: [for (final f in list.take(6)) FoodCard(f, onTap: () => context.push('/donation/${f.id}'))]);
              },
            ),
          ]),
        ),
      ]),
    );
  }
}

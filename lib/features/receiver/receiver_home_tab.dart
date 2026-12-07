import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../community/event_card.dart';
import '../shared/active_pickups.dart';
import '../shared/food_card.dart';
import '../shared/greeting_header.dart';
import 'receive_tab.dart';

class ReceiverHomeTab extends ConsumerWidget {
  const ReceiverHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(allFoodsProvider);
    final origin = ref.watch(originProvider);
    final events = ref.watch(eventsProvider);
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};
    const loading = Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: AppColors.orange)));

    Widget nearby() {
      if (foods.isLoading || origin.isLoading) return loading;
      if (foods.hasError) return Text(errText(foods.error!));
      final o = origin.valueOrNull;
      if (o == null) return const NeedLocation();
      final list = nearbyFoods(foods.valueOrNull ?? const [], o, AppConfig.maxPickupKm);
      if (list.isEmpty) return EmptyState('No food donations near you right now'.tr, icon: Icons.restaurant);
      return CardGrid(children: [
        for (final (f, d) in list.take(4)) FoodCard(f, distance: d, onTap: () => context.push('/donation/${f.id}')),
      ]);
    }

    return ContentBox(
      maxWidth: Responsive.listWidth,
      child: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.only(bottom: 12), children: [
            const GreetingHeader(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const ActivePickups(isDonor: false),
                SectionTitle(ref.t('Active Donations')),
                nearby(),
                SectionTitle(ref.t('Live Events')),
                events.when(
                  loading: () => loading,
                  error: (e, _) => Text(errText(e)),
                  data: (all) {
                    final list = all.where((e) => !e.isExpired && !e.cancelled).take(4).toList();
                    if (list.isEmpty) return Text('No events yet'.tr, style: const TextStyle(color: AppColors.textGrey));
                    return CardGrid(children: [for (final e in list) EventCard(e, joined: joined.contains(e.id))]);
                  },
                ),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: ContentBox(
            child: PrimaryButton(
              label: ref.t('Request food'),
              onPressed: () => ref.read(shellTabProvider.notifier).state = 1,
            ),
          ),
        ),
      ]),
    );
  }
}

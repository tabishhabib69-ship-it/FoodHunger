import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../data/providers.dart';
import '../community/community_tab.dart';
import '../donor/donor_home_tab.dart';
import '../donor/post_food_tab.dart';
import '../receiver/receive_tab.dart';
import '../receiver/receiver_home_tab.dart';
import '../shared/hungerspot_tab.dart';

/// Shell for donors and receivers: bottom bar, or a side rail on wide screens.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.isDonor});
  final bool isDonor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(shellTabProvider);
    final tabs = <Widget>[
      isDonor ? const DonorHomeTab() : const ReceiverHomeTab(),
      isDonor ? const PostFoodTab() : const ReceiveTab(),
      const HungerspotTab(),
      const CommunityTab(),
    ];
    final items = <(IconData, IconData, String)>[
      (Icons.home_outlined, Icons.home, ref.t('Home')),
      isDonor
          ? (Icons.volunteer_activism_outlined, Icons.volunteer_activism, ref.t('Donate'))
          : (Icons.inbox_outlined, Icons.inbox, ref.t('Receive')),
      (Icons.location_on_outlined, Icons.location_on, ref.t('Hungerspot')),
      (Icons.groups_outlined, Icons.groups, ref.t('Community')),
    ];
    void select(int i) => ref.read(shellTabProvider.notifier).state = i;
    final wide = Responsive.isExpanded(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: wide
            ? Row(children: [
                NavigationRail(
                  backgroundColor: Colors.white,
                  indicatorColor: AppColors.orange.withValues(alpha: .18),
                  selectedIndex: index,
                  onDestinationSelected: select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final (icon, selected, label) in items)
                      NavigationRailDestination(
                          icon: Icon(icon), selectedIcon: Icon(selected, color: AppColors.orange), label: Text(label)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: tabs[index]),
              ])
            : tabs[index],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              backgroundColor: Colors.white,
              indicatorColor: AppColors.orange.withValues(alpha: .18),
              selectedIndex: index,
              onDestinationSelected: select,
              destinations: [
                for (final (icon, selected, label) in items)
                  NavigationDestination(icon: Icon(icon), selectedIcon: Icon(selected, color: AppColors.orange), label: label),
              ],
            ),
    );
  }
}

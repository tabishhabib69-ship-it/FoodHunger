import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../data/providers.dart';
import '../community/community_tab.dart';
import '../donor/donor_home_tab.dart';
import '../donor/post_food_tab.dart';
import '../receiver/receive_tab.dart';
import '../receiver/receiver_home_tab.dart';
import '../shared/hungerspot_tab.dart';

/// Bottom-navigation shell for donors and receivers.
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
    return Scaffold(
      body: SafeArea(bottom: false, child: tabs[index]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.orange.withOpacity(.18),
        selectedIndex: index,
        onDestinationSelected: (i) => ref.read(shellTabProvider.notifier).state = i,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home, color: AppColors.orange), label: ref.t('Home')),
          NavigationDestination(
            icon: Icon(isDonor ? Icons.volunteer_activism_outlined : Icons.inbox_outlined),
            selectedIcon: Icon(isDonor ? Icons.volunteer_activism : Icons.inbox, color: AppColors.orange),
            label: isDonor ? ref.t('Donate') : ref.t('Receive'),
          ),
          NavigationDestination(
              icon: const Icon(Icons.location_on_outlined),
              selectedIcon: const Icon(Icons.location_on, color: AppColors.orange),
              label: ref.t('Hungerspot')),
          NavigationDestination(
              icon: const Icon(Icons.groups_outlined),
              selectedIcon: const Icon(Icons.groups, color: AppColors.orange),
              label: ref.t('Community')),
        ],
      ),
    );
  }
}

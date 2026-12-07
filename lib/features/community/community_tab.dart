import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../shared/greeting_header.dart';
import 'events_tab.dart';
import 'explore_tab.dart';
import 'groups_tab.dart';

class CommunityTab extends ConsumerStatefulWidget {
  const CommunityTab({super.key});
  @override
  ConsumerState<CommunityTab> createState() => _CommunityTabState();
}

class _CommunityTabState extends ConsumerState<CommunityTab> {
  int _sub = 0;

  @override
  Widget build(BuildContext context) {
    final labels = [ref.t('Explore'), ref.t('Groups'), ref.t('Events')];
    return ContentBox(
      maxWidth: Responsive.listWidth,
      child: Column(children: [
      const GreetingHeader(),
      Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _sub = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _sub == i ? AppColors.orange : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(labels[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600, color: _sub == i ? Colors.white : AppColors.textGrey)),
                ),
              ),
            ),
        ]),
      ),
      Expanded(child: [const ExploreTab(), const GroupsTab(), const EventsTab()][_sub]),
    ]),
    );
  }
}

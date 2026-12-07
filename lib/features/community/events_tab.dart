import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import 'event_card.dart';

class EventsTab extends ConsumerWidget {
  const EventsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(langProvider);
    final events = ref.watch(eventsProvider);
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};
    final me = ref.watch(profileProvider).valueOrNull;
    final canOrganise = me != null && (me.isDonor || me.isAdmin);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, children: [
          if (canOrganise)
            FilledButton.icon(
              onPressed: () => context.push('/create-event'),
              icon: const Icon(Icons.add),
              label: Text('Create Event'.tr),
            ),
          OutlinedButton.icon(
            onPressed: () => context.push('/my-events'),
            icon: const Icon(Icons.event_available),
            label: Text(ref.t('My Events')),
          ),
        ]),
      ),
      Expanded(
        child: events.body((list) {
          if (list.isEmpty) return SingleChildScrollView(child: EmptyState('No events yet'.tr, icon: Icons.event_outlined));
          // upcoming first, then past
          final sorted = [...list.where((e) => !e.isExpired), ...list.where((e) => e.isExpired).toList().reversed];
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            CardGrid(children: [for (final e in sorted) EventCard(e, joined: joined.contains(e.id))]),
          ]);
        }),
      ),
    ]);
  }
}

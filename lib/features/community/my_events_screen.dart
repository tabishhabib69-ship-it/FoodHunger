import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'event_card.dart';

/// Events I registered for and events I organise.
class MyEventsScreen extends ConsumerWidget {
  const MyEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};
    final uid = ref.read(repoProvider).uid;

    return AppPage(
      title: ref.t('My Community Events'),
      maxWidth: Responsive.listWidth,
      orange: true,
      body: events.body((all) {
        final organised = all.where((e) => e.creatorId == uid).toList();
        final mine = all.where((e) => joined.contains(e.id)).toList();
        final upcoming = mine.where((e) => !e.isExpired).toList();
        final past = mine.where((e) => e.isExpired).toList();
        if (mine.isEmpty && organised.isEmpty) {
          return EmptyState('You have not registered for any event yet'.tr, icon: Icons.event_busy);
        }
        List<Widget> section(String title, List<EventM> list) => list.isEmpty
            ? const []
            : [SectionTitle(title), CardGrid(children: [for (final e in list) EventCard(e, joined: joined.contains(e.id))])];
        return ListView(padding: const EdgeInsets.all(16), children: [
          ...section(ref.t('Organised by me'), organised),
          ...section(ref.t('Upcoming'), upcoming),
          ...section(ref.t('Past Events'), past),
        ]);
      }),
    );
  }
}

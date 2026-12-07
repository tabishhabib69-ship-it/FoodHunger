import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Events I registered for: Upcoming and Past.
class MyEventsScreen extends ConsumerWidget {
  const MyEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};

    return Scaffold(
      appBar: orangeAppBar(ref.t('My Community Events')),
      body: events.body((all) {
        final mine = all.where((e) => joined.contains(e.id)).toList();
        final upcoming = mine.where((e) => !e.isExpired).toList();
        final past = mine.where((e) => e.isExpired).toList();
        if (mine.isEmpty) return const EmptyState('You have not registered for any event yet', icon: Icons.event_busy);

        Widget card(EventM e, bool isPast) => AppCard(
              color: isPast ? Colors.grey.shade100 : Colors.white,
              onTap: () => context.push('/event/${e.id}'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(e.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: isPast ? AppColors.textGrey : AppColors.textDark))),
                  StatusChip(isPast ? 'expired' : 'received').withLabel(isPast ? ref.t('Expired') : ref.t('Registered')),
                ]),
                const SizedBox(height: 6),
                Text(fmtDateTime(e.eventDate), style: const TextStyle(fontSize: 12)),
                Text(e.location, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                Text('By ${e.organizerName}', style: const TextStyle(color: AppColors.orange, fontSize: 12)),
                if (!isPast) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(42)),
                    onPressed: () => ref.read(repoProvider).leaveEvent(e.id),
                    icon: const Icon(Icons.logout, size: 18),
                    label: Text(ref.t('Leave Event')),
                  ),
                ],
              ]),
            );

        return ListView(padding: const EdgeInsets.all(16), children: [
          if (upcoming.isNotEmpty) ...[SectionTitle(ref.t('Upcoming')), for (final e in upcoming) card(e, false)],
          if (past.isNotEmpty) ...[SectionTitle(ref.t('Past Events')), for (final e in past) card(e, true)],
        ]);
      }),
    );
  }
}

extension on StatusChip {
  /// StatusChip shows the raw status word; this swaps in a friendlier label.
  Widget withLabel(String label) {
    final c = StatusChip.colorOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

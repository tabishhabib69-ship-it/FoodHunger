import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class EventsTab extends ConsumerWidget {
  const EventsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};
    final uid = ref.read(repoProvider).uid;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(children: [
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(44)),
              onPressed: () => context.push('/create-event'),
              icon: const Icon(Icons.add),
              label: const Text('Create Event'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.orange, side: const BorderSide(color: AppColors.orange), minimumSize: const Size.fromHeight(44)),
              onPressed: () => context.push('/my-events'),
              icon: const Icon(Icons.event_available),
              label: Text(ref.t('My Events')),
            ),
          ),
        ]),
      ),
      Expanded(
        child: events.body((list) {
          if (list.isEmpty) return const EmptyState('No events yet', icon: Icons.event_outlined);
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final e = list[i];
              final isJoined = joined.contains(e.id);
              return AppCard(
                padding: EdgeInsets.zero,
                color: e.isExpired ? Colors.grey.shade100 : Colors.white,
                onTap: () => context.push('/event/${e.id}'),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(16)),
                    child: e.imageUrl != null
                        ? Image.network(e.imageUrl!, width: 96, height: 110, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _ph())
                        : _ph(),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(fmtDateTime(e.eventDate), style: const TextStyle(fontSize: 12)),
                        Text(e.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, children: [
                          if (e.isExpired) _tag(ref.t('Expired'), AppColors.red),
                          if (isJoined) _tag(ref.t('Registered'), AppColors.green),
                          if (e.creatorId == uid) _tag('Organizer', AppColors.orange),
                        ]),
                      ]),
                    ),
                  ),
                ]),
              );
            },
          );
        }),
      ),
    ]);
  }

  Widget _ph() => Container(width: 96, height: 110, color: AppColors.orange.withOpacity(.15), child: const Icon(Icons.event, color: AppColors.orange, size: 36));

  Widget _tag(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: c.withOpacity(.15), borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700)),
      );
}

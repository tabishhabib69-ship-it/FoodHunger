import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});
  final String eventId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text('This will remove the event and all registrations.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete', style: TextStyle(color: AppColors.red))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(repoProvider).deleteEvent(eventId);
      if (context.mounted) {
        toast(context, 'Event deleted');
        context.pop();
      }
    } catch (e) {
      if (context.mounted) toast(context, errText(e), error: true);
    }
  }

  Future<void> _report(BuildContext context, WidgetRef ref, String title, String? ownerId) async {
    await ref.read(repoProvider).report(
        targetType: 'event', targetId: eventId, ownerId: ownerId, title: title, reason: reportReasons[2]);
    if (context.mounted) toast(context, 'Reported. Thank you!');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ev = ref.watch(eventProvider(eventId));
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};
    final uid = ref.read(repoProvider).uid;

    return Scaffold(
      appBar: AppBar(title: Text(ref.t('Events'))),
      body: ev.body((e) {
        final mine = e.creatorId == uid;
        final isJoined = joined.contains(e.id);
        return ListView(padding: const EdgeInsets.all(16), children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: e.imageUrl != null
                ? Image.network(e.imageUrl!, height: 190, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _ph())
                : _ph(),
          ),
          const SizedBox(height: 14),
          Text(e.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _chip(Icons.calendar_today, fmtDate(e.eventDate)),
            _chip(Icons.access_time, fmtTime(e.eventDate)),
          ]),
          const SizedBox(height: 8),
          _chip(Icons.location_on_outlined, e.location),
          const SizedBox(height: 14),
          Row(children: [
            Avatar(name: e.organizerName, radius: 18),
            const SizedBox(width: 10),
            Expanded(child: Text('Organized by ${e.organizerName}', style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 12),
          Text(e.description, style: const TextStyle(color: AppColors.textGrey, height: 1.5)),
          const SizedBox(height: 24),
          if (mine) ...[
            PrimaryButton(label: 'View Registrations', color: AppColors.green, onPressed: () => context.push('/event-registrations/${e.id}')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(50)),
              onPressed: () => _delete(context, ref),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete Event'),
            ),
          ] else if (e.isExpired)
            const PrimaryButton(label: 'Event expired', onPressed: null)
          else if (isJoined)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(50)),
              onPressed: () async {
                await ref.read(repoProvider).leaveEvent(e.id);
                if (context.mounted) toast(context, 'You left the event');
              },
              icon: const Icon(Icons.logout),
              label: Text(ref.t('Leave Event')),
            )
          else
            PrimaryButton(label: 'Register', onPressed: () => context.push('/event-register/${e.id}')),
          if (!mine)
            TextButton.icon(
              onPressed: () => _report(context, ref, e.title, e.creatorId),
              icon: const Icon(Icons.flag_outlined, color: AppColors.textGrey),
              label: const Text('Report event', style: TextStyle(color: AppColors.textGrey)),
            ),
        ]);
      }),
    );
  }

  Widget _ph() => Container(height: 190, color: AppColors.orange.withOpacity(.15), child: const Center(child: Icon(Icons.event, size: 56, color: AppColors.orange)));

  Widget _chip(IconData i, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 16, color: AppColors.orange),
          const SizedBox(width: 6),
          Flexible(child: Text(t, style: const TextStyle(fontSize: 12))),
        ]),
      );
}

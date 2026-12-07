import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/geo.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/report.dart';
import '../shared/tracking_map.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});
  final String eventId;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    if (!await confirmDialog(context, 'Cancel this event?'.tr, message: 'Registered people will be told.'.tr) || !context.mounted) {
      return;
    }
    await runAction(context, () => ref.read(repoProvider).cancelEvent(eventId), done: 'Event cancelled'.tr);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (!await confirmDialog(context, 'Delete event?'.tr, message: 'This will remove the event and all registrations.'.tr) ||
        !context.mounted) {
      return;
    }
    final ok = await runAction(context, () => ref.read(repoProvider).deleteEvent(eventId), done: 'Event deleted'.tr);
    if (ok && context.mounted) goBack(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};
    final uid = ref.read(repoProvider).uid;

    return AppPage(
      title: ref.t('Events'),
      body: events.body((all) {
        final EventM? e = all.where((e) => e.id == eventId).firstOrNull;
        if (e == null) return EmptyState('Event not found'.tr);
        final mine = e.creatorId == uid;
        final isJoined = joined.contains(e.id);
        return ListView(padding: const EdgeInsets.all(16), children: [
          AspectRatio(aspectRatio: 16 / 9, child: NetImage(e.imageUrl, radius: 16, icon: Icons.event)),
          const SizedBox(height: 14),
          Text(e.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          if (e.cancelled) Align(alignment: AlignmentDirectional.centerStart, child: StatusChip('cancelled', label: 'Cancelled'.tr)),
          InfoRow(Icons.calendar_today, 'Date'.tr, fmtDateTime(e.eventDate)),
          InfoRow(Icons.location_on_outlined, 'Venue'.tr, e.location),
          InfoRow(Icons.person_outline, 'Organized by'.tr, e.organizerName),
          InfoRow(
            Icons.people_outline,
            'Registered'.tr,
            e.capacity == null ? '${e.registered}' : '{n} of {max} places taken'.trf({'n': e.registered, 'max': e.capacity!}),
          ),
          const SizedBox(height: 10),
          Text(e.description, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 14),
          if (isRealPoint(e.lat, e.lng)) SizedBox(height: 200, child: TrackingMap(pickup: (e.lat!, e.lng!))),
          const SizedBox(height: 20),
          if (mine) ...[
            PrimaryButton(
                label: 'View Registrations'.tr, color: AppColors.green, onPressed: () => context.push('/event-registrations/${e.id}')),
            const SizedBox(height: 10),
            if (!e.cancelled && !e.isExpired) ...[
              OutlinedButton.icon(
                  onPressed: () => context.push('/event-edit/${e.id}'), icon: const Icon(Icons.edit_outlined), label: Text('Edit event'.tr)),
              OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
                  onPressed: () => _cancel(context, ref),
                  icon: const Icon(Icons.event_busy),
                  label: Text('Cancel event'.tr)),
            ],
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.red),
              onPressed: () => _delete(context, ref),
              icon: const Icon(Icons.delete_outline),
              label: Text('Delete Event'.tr),
            ),
          ] else if (e.cancelled)
            PrimaryButton(label: 'This event was cancelled'.tr, onPressed: null)
          else if (e.isExpired)
            PrimaryButton(label: 'Event expired'.tr, onPressed: null)
          else if (isJoined)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(50)),
              onPressed: () => runAction(context, () => ref.read(repoProvider).leaveEvent(e.id), done: 'You left the event'.tr),
              icon: const Icon(Icons.logout),
              label: Text(ref.t('Leave Event')),
            )
          else if (e.isFull)
            PrimaryButton(label: 'Event is full'.tr, onPressed: null)
          else
            PrimaryButton(label: 'Register'.tr, onPressed: () => context.push('/event-register/${e.id}')),
          if (!mine)
            TextButton.icon(
              onPressed: () => reportContent(context, ref, type: 'event', id: e.id, ownerId: e.creatorId, title: e.title),
              icon: const Icon(Icons.flag_outlined, color: AppColors.textGrey),
              label: Text('Report event'.tr, style: const TextStyle(color: AppColors.textGrey)),
            ),
        ]);
      }),
    );
  }
}

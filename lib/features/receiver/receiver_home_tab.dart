import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/greeting_header.dart';

class ReceiverHomeTab extends ConsumerWidget {
  const ReceiverHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(availableFoodsProvider);
    final events = ref.watch(eventsProvider);
    final joined = ref.watch(myEventIdsProvider).valueOrNull ?? <String>{};

    return Column(children: [
      const GreetingHeader(),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), children: [
          SectionTitle(ref.t('Active Donations')),
          foods.when(
            loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
            error: (e, _) => Text(errText(e)),
            data: (list) {
              if (list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No food donations available right now', style: TextStyle(color: AppColors.textGrey)),
                );
              }
              return SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _ActiveDonationCard(list[i]),
                ),
              );
            },
          ),
          SectionTitle(ref.t('Live Events')),
          events.when(
            loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
            error: (e, _) => Text(errText(e)),
            data: (list) {
              if (list.isEmpty) {
                return const Text('No events yet', style: TextStyle(color: AppColors.textGrey));
              }
              return SizedBox(
                height: 250,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _EventCard(list[i], joined: joined.contains(list[i].id)),
                ),
              );
            },
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: PrimaryButton(
          label: ref.t('Request food'),
          onPressed: () => ref.read(shellTabProvider.notifier).state = 1,
        ),
      ),
    ]);
  }
}

class _ActiveDonationCard extends StatelessWidget {
  const _ActiveDonationCard(this.f);
  final FoodPost f;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 270,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(f.mealName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            Text('${f.quantity} packs', style: const TextStyle(color: Colors.white70)),
            Text('Expires ${fmtTime(f.expiryTime)}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
            const Spacer(),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.orange, shape: const StadiumBorder()),
              onPressed: () => context.push('/donation/${f.id}'),
              child: const Text('View details'),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: f.imageUrl != null
              ? Image.network(f.imageUrl!, width: 90, height: 90, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _ph())
              : _ph(),
        ),
      ]),
    );
  }

  Widget _ph() => Container(width: 90, height: 90, color: Colors.white24, child: const Icon(Icons.restaurant, color: Colors.white, size: 36));
}

class _EventCard extends ConsumerWidget {
  const _EventCard(this.e, {required this.joined});
  final EventM e;
  final bool joined;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expired = e.isExpired;
    return SizedBox(
      width: 240,
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push('/event/${e.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Stack(children: [
              SizedBox(
                height: 100,
                width: double.infinity,
                child: e.imageUrl != null
                    ? ColorFiltered(
                        colorFilter: expired ? const ColorFilter.mode(Colors.grey, BlendMode.saturation) : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                        child: Image.network(e.imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: AppColors.orange.withOpacity(.2))),
                      )
                    : Container(color: AppColors.orange.withOpacity(.2), child: const Icon(Icons.event, size: 40, color: AppColors.orange)),
              ),
              if (expired)
                const Positioned.fill(child: Center(child: Text('EXPIRED', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('by ${e.organizerName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
              const SizedBox(height: 4),
              Text(fmtDateTime(e.eventDate), style: const TextStyle(fontSize: 11)),
              Text(e.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textGrey)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: expired ? Colors.grey.shade300 : (joined ? AppColors.green.withOpacity(.2) : AppColors.orange.withOpacity(.15)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  expired ? ref.t('Expired') : (joined ? '${ref.t('Joined')} ✓' : 'Tap to join'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w600, color: expired ? Colors.grey : (joined ? AppColors.green : AppColors.orange)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

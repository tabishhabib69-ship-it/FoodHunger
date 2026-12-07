import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'active_pickups.dart';
import 'tracking_map.dart';

/// One detail screen for both roles: the donor manages the donation here,
/// the receiver requests it.
class DonationDetailScreen extends ConsumerStatefulWidget {
  const DonationDetailScreen({super.key, required this.foodId});
  final String foodId;
  @override
  ConsumerState<DonationDetailScreen> createState() => _DonationDetailScreenState();
}

class _DonationDetailScreenState extends ConsumerState<DonationDetailScreen> {
  bool _busy = false;

  Future<void> _request(FoodPost f, ({double lat, double lng}) origin) async {
    setState(() => _busy = true);
    String? id;
    await runAction(context, () async {
      id = await ref.read(repoProvider).requestFood(f.id, lat: origin.lat, lng: origin.lng);
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (id != null) context.pushReplacement('/waiting/$id');
  }

  Future<void> _cancel(FoodPost f, PickupRequest? active) async {
    String? reason;
    if (active?.isAccepted ?? false) {
      reason = await textDialog(context, 'This pickup is already accepted. Why are you cancelling?'.tr, required: true);
      if (reason == null) return;
    } else {
      final ok = await confirmDialog(context, 'Cancel this donation?'.tr,
          message: active == null ? null : 'The receiver who requested it will be told.'.tr);
      if (!ok) return;
    }
    if (!mounted) return;
    await runAction(context, () => ref.read(repoProvider).cancelDonation(f.id, reason), done: 'Donation cancelled'.tr);
  }

  Future<void> _delete(FoodPost f) async {
    if (!await confirmDialog(context, 'Delete this donation?'.tr, message: 'This cannot be undone.'.tr)) return;
    if (!mounted) return;
    final ok = await runAction(context, () => ref.read(repoProvider).deleteFood(f.id), done: 'Donation deleted'.tr);
    if (ok && mounted) goBack(context, '/my-donations');
  }

  @override
  Widget build(BuildContext context) {
    final food = ref.watch(foodProvider(widget.foodId));
    final me = ref.watch(profileProvider).valueOrNull;
    return AppPage(
      title: ref.t('Donation Details'),
      orange: true,
      body: food.body((f) {
        if (f == null || me == null) return EmptyState('Donation not found'.tr);
        final mine = f.donorId == me.id;
        final requests = ref.watch(mine ? donorRequestsProvider : receiverRequestsProvider).valueOrNull ?? const <PickupRequest>[];
        final active = requests.where((r) => r.foodId == f.id && r.isActive).firstOrNull;
        return ListView(padding: const EdgeInsets.all(16), children: [
          AspectRatio(aspectRatio: 16 / 10, child: NetImage(f.imageUrl, radius: 16)),
          const SizedBox(height: 12),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(f.mealName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                const SizedBox(width: 8),
                StatusChip(f.effectiveStatus),
              ]),
              InfoRow(Icons.schedule, 'Meal type'.tr, f.mealType.tr),
              InfoRow(Icons.eco_outlined, 'Meal category'.tr, f.category.tr),
              InfoRow(Icons.inventory_2_outlined, 'Quantity'.tr, '{n} packs'.trf({'n': f.quantity})),
              InfoRow(Icons.access_time, 'Cooked Time'.tr, fmtDateTime(f.cookedTime)),
              InfoRow(Icons.timer_off_outlined, 'Expiry Time'.tr, fmtDateTime(f.expiryTime)),
              InfoRow(Icons.location_on_outlined, 'Pickup address'.tr, f.donorAddress ?? '—'),
              if (!mine) InfoRow(Icons.person_outline, 'Donor'.tr, f.donorName),
              if (mine && (f.receiverName ?? '').isNotEmpty) InfoRow(Icons.person_outline, 'Receiver'.tr, f.receiverName!),
            ]),
          ),
          if (f.hasLocation) SizedBox(height: 220, child: TrackingMap(pickup: (f.donorLat!, f.donorLng!))),
          const SizedBox(height: 16),
          if (active != null) RequestRow(active),
          if (mine) ..._donorActions(f, active) else ..._receiverActions(f, active),
        ]);
      }),
    );
  }

  List<Widget> _donorActions(FoodPost f, PickupRequest? active) {
    final canEdit = f.status == 'pending';
    final canCancel = const ['pending', 'in_progress', 'accepted'].contains(f.status);
    final canDelete = f.status == 'pending' || f.status == 'cancelled';
    return [
      if (canEdit) ...[
        PrimaryButton(label: 'Edit donation'.tr, icon: Icons.edit_outlined, onPressed: () => context.push('/donation/${f.id}/edit')),
        const SizedBox(height: 10),
      ],
      if (canCancel) ...[
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(48)),
          onPressed: () => _cancel(f, active),
          icon: const Icon(Icons.cancel_outlined),
          label: Text('Cancel donation'.tr),
        ),
        const SizedBox(height: 10),
      ],
      if (canDelete)
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.red),
          onPressed: () => _delete(f),
          icon: const Icon(Icons.delete_outline),
          label: Text('Delete donation'.tr),
        ),
    ];
  }

  List<Widget> _receiverActions(FoodPost f, PickupRequest? active) {
    if (active != null) return const [];
    final origin = ref.watch(originProvider);
    final o = origin.valueOrNull;
    final distance = o == null ? null : f.distanceFrom(o.lat, o.lng);
    String? blocked;
    if (!f.isAvailable) {
      blocked = 'No longer available'.tr;
    } else if (origin.isLoading) {
      blocked = 'Finding your location…'.tr;
    } else if (o == null) {
      blocked = 'Set your Hungerspot or allow location to request food'.tr;
    } else if (distance == null) {
      blocked = 'This donation has no pickup location'.tr;
    } else if (distance > AppConfig.maxPickupKm) {
      blocked = 'Too far: {d} away. You can only request food within {n} km.'
          .trf({'d': fmtKm(distance), 'n': AppConfig.maxPickupKm.round()});
    }
    return [
      if (distance != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('{d} from you'.trf({'d': fmtKm(distance)}), textAlign: TextAlign.center),
        ),
      if (blocked != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(blocked, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.red)),
        ),
      PrimaryButton(
        label: ref.t('Confirm Request'),
        color: AppColors.deepOrange,
        loading: _busy,
        onPressed: blocked == null && o != null ? () => _request(f, o) : null,
      ),
    ];
  }
}

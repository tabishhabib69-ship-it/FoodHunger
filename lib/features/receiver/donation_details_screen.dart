import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../core/l10n.dart';

class DonationDetailsScreen extends ConsumerStatefulWidget {
  const DonationDetailsScreen({super.key, required this.foodId});
  final String foodId;
  @override
  ConsumerState<DonationDetailsScreen> createState() => _DonationDetailsScreenState();
}

class _DonationDetailsScreenState extends ConsumerState<DonationDetailsScreen> {
  bool _loading = false;

  Future<void> _confirm(FoodPost f) async {
    final me = ref.read(profileProvider).valueOrNull;
    if (me == null) return;
    setState(() => _loading = true);
    try {
      final id = await ref.read(repoProvider).requestFood(f, me);
      if (mounted) context.pushReplacement('/waiting/$id');
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final food = ref.watch(foodProvider(widget.foodId));
    return Scaffold(
      appBar: orangeAppBar('Donation Details'),
      body: food.body((f) {
        return Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              _DonorCard(f),
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Food Details', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
                  if (f.imageUrl != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(f.imageUrl!, height: 170, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
                      ),
                    ),
                  InfoRow(Icons.restaurant_menu, 'Meal Name', f.mealName),
                  InfoRow(Icons.schedule, 'Meal Type', f.mealType),
                  InfoRow(Icons.eco_outlined, 'Category', f.category),
                  InfoRow(Icons.inventory_2_outlined, 'Quantity', '${f.quantity} Packs'),
                  InfoRow(Icons.access_time, 'Cooked Time', fmtTime(f.cookedTime)),
                  InfoRow(Icons.timer_off_outlined, 'Expiry Time', fmtTime(f.expiryTime)),
                ]),
              ),
              const SectionTitle('Pickup Method'),
              AppCard(
                color: AppColors.orange.withOpacity(.08),
                child: const Row(children: [
                  CircleAvatar(backgroundColor: AppColors.orange, child: Icon(Icons.check, color: Colors.white)),
                  SizedBox(width: 12),
                  Icon(Icons.directions_walk, color: AppColors.orange),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Self Pickup', style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('You will pick it up yourself', style: TextStyle(color: AppColors.textGrey, fontSize: 12)),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(
              label: f.isAvailable ? ref.t('Confirm Request') : 'No longer available',
              color: AppColors.deepOrange,
              loading: _loading,
              onPressed: f.isAvailable ? () => _confirm(f) : null,
            ),
          ),
        ]);
      }),
    );
  }
}

class _DonorCard extends ConsumerWidget {
  const _DonorCard(this.f);
  final FoodPost f;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Profile?>(
      future: ref.read(repoProvider).fetchProfile(f.donorId),
      builder: (_, snap) {
        final p = snap.data;
        return AppCard(
          child: Row(children: [
            Avatar(url: p?.avatarUrl, name: f.donorName, radius: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Donor', style: TextStyle(color: AppColors.textGrey, fontSize: 11)),
                Text(f.donorName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ]),
            ),
            if (p?.isVerified ?? false)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.orange.withOpacity(.15), borderRadius: BorderRadius.circular(20)),
                child: const Text('Verified', style: TextStyle(color: AppColors.orange, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
          ]),
        );
      },
    );
  }
}

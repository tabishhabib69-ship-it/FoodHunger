import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class ReportsAnalyticsScreen extends ConsumerWidget {
  const ReportsAnalyticsScreen({super.key});

  Widget _stat(IconData icon, int v, String label, Color c) => Expanded(
        child: AppCard(
          margin: const EdgeInsets.all(4),
          child: Row(children: [
            CircleAvatar(backgroundColor: c.withOpacity(.15), child: Icon(icon, color: c)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$v', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c)),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textGrey)),
            ]),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(allFoodsProvider);
    return Scaffold(
      appBar: orangeAppBar(ref.t('Reports & Analytics')),
      body: foods.body((all) {
        final total = all.length;
        final completed = all.where((f) => f.effectiveStatus == 'received').length;
        final pending = all.where((f) => f.effectiveStatus == 'pending').length;
        final inProgress = all.where((f) => f.effectiveStatus == 'in_progress' || f.effectiveStatus == 'accepted').length;
        final rate = total == 0 ? 0.0 : completed / total;

        return ListView(padding: const EdgeInsets.all(12), children: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: SectionTitle('Food Donation Stats')),
          Row(children: [
            _stat(Icons.inventory_2_outlined, total, 'Total Donations', AppColors.orange),
            _stat(Icons.check_circle_outline, completed, 'Completed', AppColors.green),
          ]),
          Row(children: [
            _stat(Icons.hourglass_empty, pending, 'Pending', AppColors.orange),
            _stat(Icons.local_shipping_outlined, inProgress, 'In Progress', AppColors.purple),
          ]),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: SectionTitle('Status Guide')),
          AppCard(
            child: Wrap(spacing: 8, runSpacing: 8, children: const [
              StatusChip('pending'),
              StatusChip('in_progress'),
              StatusChip('accepted'),
              StatusChip('received'),
              StatusChip('expired'),
            ]),
          ),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: SectionTitle('Completion Rate')),
          AppCard(
            child: Column(children: [
              Row(children: [
                const Text('Completed donations'),
                const Spacer(),
                Text('${(rate * 100).toStringAsFixed(1)}%', style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: rate, minHeight: 10, color: AppColors.orange, backgroundColor: AppColors.orange.withOpacity(.2)),
              ),
              const SizedBox(height: 6),
              Align(alignment: AlignmentDirectional.centerStart, child: Text('$completed of $total completed • $pending pending', style: const TextStyle(fontSize: 11, color: AppColors.textGrey))),
            ]),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: SectionTitle('All Donations Detail', trailing: Text('$total total', style: const TextStyle(color: AppColors.textGrey)))),
          for (final f in all) _DetailCard(f),
        ]);
      }),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard(this.f);
  final FoodPost f;

  Widget _row(IconData i, String label, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Icon(i, size: 15, color: AppColors.orange),
          const SizedBox(width: 6),
          Text('$label: ', style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(f.mealName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          StatusChip(f.effectiveStatus),
        ]),
        const SizedBox(height: 6),
        _row(Icons.person_outline, 'Donor', f.donorName),
        _row(Icons.person_pin_circle_outlined, 'Receiver', f.receiverName ?? '—'),
        _row(Icons.inventory_2_outlined, 'Quantity', '${f.quantity} packs'),
        _row(Icons.restaurant_menu, 'Meal Type', f.mealType),
        _row(Icons.access_time, 'Cooked', fmtTime(f.cookedTime)),
        _row(Icons.timer_off_outlined, 'Expires', fmtTime(f.expiryTime)),
        _row(Icons.event_note, 'Posted', fmtDateTime(f.createdAt)),
      ]),
    );
  }
}

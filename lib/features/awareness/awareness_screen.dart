import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

IconData awarenessIcon(String cat) {
  switch (cat) {
    case 'Fact':
      return Icons.info_outline;
    case 'Campaign':
      return Icons.campaign_outlined;
    case 'Success Story':
      return Icons.star_outline;
    default:
      return Icons.lightbulb_outline;
  }
}

Color awarenessColor(String cat) {
  switch (cat) {
    case 'Fact':
      return AppColors.blue;
    case 'Campaign':
      return AppColors.orange;
    case 'Success Story':
      return AppColors.purple;
    default:
      return AppColors.green;
  }
}

/// Read-only awareness feed for donors / receivers.
class AwarenessScreen extends ConsumerStatefulWidget {
  const AwarenessScreen({super.key});
  @override
  ConsumerState<AwarenessScreen> createState() => _AwarenessScreenState();
}

class _AwarenessScreenState extends ConsumerState<AwarenessScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final posts = ref.watch(awarenessProvider);
    final me = ref.watch(profileProvider).valueOrNull;

    bool visible(AwarenessPost p) {
      if (p.audience == 'All' || me == null || me.isAdmin) return true;
      return (p.audience == 'Donors' && me.isDonor) || (p.audience == 'Receivers' && me.isReceiver);
    }

    return Scaffold(
      appBar: orangeAppBar(ref.t('Awareness & Advocacy')),
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            children: [
              for (final c in ['All', ...awarenessCategories])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(c == 'All' ? 'All' : (c == 'Success Story' ? 'Success Stories' : '${c}s')),
                    selected: _filter == c,
                    selectedColor: AppColors.orange,
                    labelStyle: TextStyle(color: _filter == c ? Colors.white : AppColors.textDark),
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filter = c),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: posts.body((all) {
            final list = all.where(visible).where((p) => _filter == 'All' || p.category == _filter).toList();
            if (list.isEmpty) return const EmptyState('Nothing here yet', icon: Icons.lightbulb_outline);
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: list.length,
              itemBuilder: (_, i) => AwarenessCard(list[i]),
            );
          }),
        ),
      ]),
    );
  }
}

class AwarenessCard extends StatelessWidget {
  const AwarenessCard(this.p, {super.key, this.trailing});
  final AwarenessPost p;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = awarenessColor(p.category);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: c.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(awarenessIcon(p.category), size: 13, color: c),
              const SizedBox(width: 4),
              Text(p.category, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(width: 6),
          if (p.audience != 'All')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(20)),
              child: Text(p.audience, style: const TextStyle(fontSize: 10)),
            ),
          const Spacer(),
          if (trailing != null) trailing!,
        ]),
        const SizedBox(height: 8),
        if (p.imageUrl != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(p.imageUrl!, height: 140, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
            ),
          ),
        Text(p.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(p.content, style: const TextStyle(color: AppColors.textGrey, height: 1.4)),
        const SizedBox(height: 6),
        Text(fmtDate(p.createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
      ]),
    );
  }
}

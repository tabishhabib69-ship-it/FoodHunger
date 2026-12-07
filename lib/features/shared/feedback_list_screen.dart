import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Ratings I received (with average) and ratings I gave.
class FeedbackListScreen extends ConsumerWidget {
  const FeedbackListScreen({super.key});

  Widget _list(List<FeedbackM> list, {required bool received}) {
    if (list.isEmpty) return EmptyState('No ratings yet'.tr, icon: Icons.star_border);
    final average = list.fold<int>(0, (a, f) => a + f.rating) / list.length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (received)
        AppCard(
          child: Column(children: [
            Text(average.toStringAsFixed(1), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.orange)),
            Text('Average of {n} ratings'.trf({'n': list.length})),
          ]),
        ),
      for (final f in list)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(children: [
              for (var i = 1; i <= 5; i++) Icon(i <= f.rating ? Icons.star : Icons.star_border, size: 18, color: AppColors.orange),
            ]),
            if (received && f.name.isNotEmpty) Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (f.message.isNotEmpty) Text(f.message),
            Text(fmtDate(f.createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
          ]),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedbackProvider);
    final myId = ref.read(repoProvider).uid;
    return DefaultTabController(
      length: 2,
      child: AppPage(
        title: ref.t('Feedback & ratings'),
        fallback: '/profile',
        body: Column(children: [
          TabBar(labelColor: AppColors.orange, indicatorColor: AppColors.orange, tabs: [
            Tab(text: 'Received'.tr),
            Tab(text: 'Given'.tr),
          ]),
          Expanded(
            child: async.body((all) => TabBarView(children: [
                  _list(all.where((f) => f.toUser == myId).toList(), received: true),
                  _list(all.where((f) => f.fromUser == myId).toList(), received: false),
                ])),
          ),
        ]),
      ),
    );
  }
}

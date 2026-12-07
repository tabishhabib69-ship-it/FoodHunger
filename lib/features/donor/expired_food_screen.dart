import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import 'food_tile.dart';

class ExpiredFoodScreen extends ConsumerWidget {
  const ExpiredFoodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(myFoodsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(ref.t('Expired Food'))),
      body: foods.body((all) {
        final list = all.where((f) => f.isExpired).toList();
        if (list.isEmpty) return const EmptyState('Nothing has expired. Great job!', icon: Icons.check_circle_outline);
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (_, i) => FoodTile(list[i], expiredStyle: true),
        );
      }),
    );
  }
}

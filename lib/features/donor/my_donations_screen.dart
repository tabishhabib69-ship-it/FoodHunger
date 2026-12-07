import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import 'food_tile.dart';

class MyDonationsScreen extends ConsumerWidget {
  const MyDonationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(myFoodsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(ref.t('My Donations'))),
      body: foods.body((list) {
        if (list.isEmpty) return const EmptyState('No donations yet', icon: Icons.restaurant);
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (_, i) => FoodTile(list[i]),
        );
      }),
    );
  }
}

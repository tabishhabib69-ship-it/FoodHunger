import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'food_card.dart';

/// A pushed page listing the donor's own donations as photo cards.
class MyFoodListPage extends ConsumerWidget {
  const MyFoodListPage({super.key, required this.title, required this.where, required this.empty});
  final String title, empty;
  final bool Function(FoodPost) where;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(myFoodsProvider);
    return AppPage(
      title: ref.t(title),
      maxWidth: Responsive.listWidth,
      body: foods.body((all) {
        final list = all.where(where).toList();
        if (list.isEmpty) return EmptyState(empty.tr, icon: Icons.restaurant);
        return ListView(padding: const EdgeInsets.all(16), children: [
          CardGrid(children: [for (final f in list) FoodCard(f, onTap: () => context.push('/donation/${f.id}'))]),
        ]);
      }),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import 'food_form.dart';

class EditFoodScreen extends ConsumerWidget {
  const EditFoodScreen({super.key, required this.foodId});
  final String foodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final food = ref.watch(foodProvider(foodId));
    return AppPage(
      title: ref.t('Edit donation'),
      fallback: '/donation/$foodId',
      body: food.body((f) {
        if (f == null) return EmptyState('Donation not found'.tr);
        if (f.status != 'pending') return EmptyState('Only a pending donation can be edited'.tr);
        return FoodForm(key: ValueKey(f.id), food: f, onSaved: () => goBack(context, '/donation/$foodId'));
      }),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// One row in "My Donations" / "Recent donations".
class FoodTile extends StatelessWidget {
  const FoodTile(this.food, {super.key, this.expiredStyle = false});
  final FoodPost food;
  final bool expiredStyle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: expiredStyle ? const Color(0xFFFFEBEE) : Colors.white,
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: food.imageUrl != null
              ? Image.network(food.imageUrl!, width: 54, height: 54, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _placeholder())
              : _placeholder(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(food.mealName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text('${food.quantity} packs • ${food.category}', style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
            Text(fmtDate(food.createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
          ]),
        ),
        StatusChip(food.effectiveStatus),
      ]),
    );
  }

  Widget _placeholder() => Container(
        width: 54,
        height: 54,
        color: AppColors.orange.withOpacity(.15),
        child: const Icon(Icons.restaurant, color: AppColors.orange),
      );
}

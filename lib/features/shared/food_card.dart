import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// The one card used for food everywhere: photo on top, then title, packs,
/// distance and status. Height follows the content so large text cannot overflow.
class FoodCard extends StatelessWidget {
  const FoodCard(this.food, {super.key, this.onTap, this.distance, this.showStatus = true, this.showDonor = false});
  final FoodPost food;
  final VoidCallback? onTap;
  final double? distance;
  final bool showStatus, showDonor;

  @override
  Widget build(BuildContext context) {
    const grey = TextStyle(color: AppColors.textGrey, fontSize: 12);
    final expired = food.isExpired;
    return AppCard(
      padding: EdgeInsets.zero,
      margin: EdgeInsets.zero,
      color: expired ? const Color(0xFFFFEBEE) : null,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(aspectRatio: 16 / 9, child: NetImage(food.imageUrl)),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(food.mealName,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              if (showStatus) ...[const SizedBox(width: 8), StatusChip(food.effectiveStatus)],
            ]),
            const SizedBox(height: 4),
            Wrap(spacing: 10, runSpacing: 2, children: [
              Text('{n} packs'.trf({'n': food.quantity}), style: grey),
              Text(food.category.tr, style: grey),
              if (distance != null)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.near_me_outlined, size: 13, color: AppColors.orange),
                  const SizedBox(width: 3),
                  Text(fmtKm(distance!), style: const TextStyle(color: AppColors.orange, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
            ]),
            if (showDonor) Text('By {name}'.trf({'name': food.donorName}), maxLines: 1, overflow: TextOverflow.ellipsis, style: grey),
            Text(
              (expired ? 'Expired on {time}' : 'Expires {time}').trf({'time': fmtDateTime(food.expiryTime)}),
              style: TextStyle(color: expired ? AppColors.red : AppColors.textGrey, fontSize: 11),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Small square photo of a food item for request rows and tracking screens.
class FoodThumb extends StatelessWidget {
  const FoodThumb(this.url, {super.key, this.size = 56});
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) => NetImage(url, width: size, height: size, radius: 10);
}

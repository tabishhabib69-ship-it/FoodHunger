import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/active_pickups.dart';
import '../shared/food_card.dart';

/// Pending food within [maxKm] of [origin], nearest first.
List<(FoodPost, double)> nearbyFoods(List<FoodPost> all, ({double lat, double lng}) origin, double maxKm) {
  final out = <(FoodPost, double)>[];
  for (final f in all) {
    if (!f.isAvailable) continue;
    final d = f.distanceFrom(origin.lat, origin.lng);
    if (d != null && d <= maxKm && d <= AppConfig.maxPickupKm) out.add((f, d));
  }
  out.sort((a, b) => a.$2.compareTo(b.$2));
  return out;
}

/// Shown when there is neither a saved Hungerspot nor a GPS position.
class NeedLocation extends ConsumerWidget {
  const NeedLocation({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(children: [
        EmptyState('Set your Hungerspot or allow location to see food near you'.tr, icon: Icons.location_off_outlined),
        Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
          OutlinedButton(onPressed: () => ref.read(shellTabProvider.notifier).state = 2, child: Text('Set Hungerspot'.tr)),
          TextButton(onPressed: () => ref.invalidate(originProvider), child: Text('Try my location again'.tr)),
        ]),
      ]);
}

/// "Receive" tab: food within 10 km plus my active requests.
class ReceiveTab extends ConsumerStatefulWidget {
  const ReceiveTab({super.key});
  @override
  ConsumerState<ReceiveTab> createState() => _ReceiveTabState();
}

class _ReceiveTabState extends ConsumerState<ReceiveTab> {
  double _maxKm = AppConfig.maxPickupKm;

  @override
  Widget build(BuildContext context) {
    final foods = ref.watch(allFoodsProvider);
    final origin = ref.watch(originProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(ref.t('Receive')), automaticallyImplyLeading: false),
      body: ContentBox(
        maxWidth: Responsive.listWidth,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          const ActivePickups(isDonor: false),
          SectionTitle(ref.t('Active Donations')),
          if (origin.isLoading || foods.isLoading)
            const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: AppColors.orange)))
          else if (foods.hasError)
            Text(errText(foods.error!))
          else if (origin.valueOrNull == null)
            const NeedLocation()
          else ...[
            Row(children: [
              Text('Within {d}'.trf({'d': fmtKm(_maxKm)}), style: const TextStyle(fontWeight: FontWeight.w600)),
              Expanded(
                child: Slider(
                  value: _maxKm,
                  min: 1,
                  max: AppConfig.maxPickupKm,
                  divisions: AppConfig.maxPickupKm.round() - 1,
                  activeColor: AppColors.orange,
                  label: fmtKm(_maxKm),
                  onChanged: (v) => setState(() => _maxKm = v),
                ),
              ),
            ]),
            Builder(builder: (context) {
              final list = nearbyFoods(foods.valueOrNull ?? const [], origin.valueOrNull!, _maxKm);
              if (list.isEmpty) {
                return EmptyState('No food available near you right now.\nCheck back soon!'.tr, icon: Icons.restaurant);
              }
              return CardGrid(children: [
                for (final (f, d) in list)
                  FoodCard(f, distance: d, showDonor: true, onTap: () => context.push('/donation/${f.id}')),
              ]);
            }),
          ],
        ]),
      ),
    );
  }
}

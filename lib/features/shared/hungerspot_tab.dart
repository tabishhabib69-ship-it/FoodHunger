import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import 'greeting_header.dart';
import 'location_picker.dart';

/// "Hungerspot" tab: pin your pickup / drop-off spot.
class HungerspotTab extends ConsumerWidget {
  const HungerspotTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    // Scrolls on short (landscape) screens instead of overflowing.
    return profile.body((p) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
        child: SizedBox(
        height: math.max(box.maxHeight, 440),
        child: ContentBox(
          maxWidth: 900,
          child: Column(children: [
            const GreetingHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(ref.t('Pin your spot in the navigation map below'), style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            Expanded(
              child: LocationPicker(
                // rebuilt if the saved spot changes
                key: ValueKey('${p?.lat}-${p?.lng}'),
                initial: (p != null && p.hasSpot) ? LatLng(p.lat!, p.lng!) : null,
                buttonLabel: ref.t('Confirm spot'),
                onConfirm: (pos, address) async {
                  await ref.read(repoProvider).updateSpot(pos.latitude, pos.longitude, address);
                  ref.invalidate(profileProvider);
                  if (context.mounted) toast(context, 'Your Hungerspot has been saved'.tr);
                },
              ),
            ),
          ]),
        )))));
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/tracking_map.dart';

/// Donor watches the receiver: waiting -> on the way -> received.
class TrackingReceiverScreen extends ConsumerWidget {
  const TrackingReceiverScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reqAsync = ref.watch(requestProvider(requestId));
    final me = ref.watch(profileProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(ref.t('Tracking Receiver'))),
      body: reqAsync.body((PickupRequest? r) {
        if (r == null) return const EmptyState('Request not found');

        final done = r.status == 'completed';
        final closed = r.status == 'rejected' || r.status == 'expired' || r.status == 'cancelled';

        late final Color bannerColor;
        late final IconData bannerIcon;
        late final String bannerText;
        if (done) {
          bannerColor = AppColors.green;
          bannerIcon = Icons.check_circle;
          bannerText = '${ref.t('Food has been received!')} 🎉';
        } else if (closed) {
          bannerColor = AppColors.red;
          bannerIcon = Icons.cancel;
          bannerText = 'This request was ${r.status}';
        } else if (!r.receiverConfirmed) {
          bannerColor = AppColors.orange;
          bannerIcon = Icons.hourglass_top;
          bannerText = 'Waiting for receiver to confirm location…';
        } else {
          bannerColor = AppColors.orange;
          bannerIcon = Icons.directions_walk;
          bannerText = 'Receiver is on the way…';
        }

        return Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: bannerColor.withOpacity(.12),
            child: Row(children: [
              Icon(bannerIcon, color: bannerColor),
              const SizedBox(width: 10),
              Expanded(child: Text(bannerText, style: TextStyle(color: bannerColor, fontWeight: FontWeight.w600))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Align(alignment: AlignmentDirectional.centerStart, child: MapLegend(receiverLabel: done ? 'Receiver' : (r.receiverConfirmed ? 'Receiver' : 'Receiver (waiting…)'))),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TrackingMap(
                donor: (me != null && me.hasSpot) ? LatLng(me.lat!, me.lng!) : null,
                receiver: r.hasReceiverLocation ? LatLng(r.receiverLat!, r.receiverLng!) : null,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(done ? '' : 'Button enables once receiver confirms receipt',
                  style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
              const SizedBox(height: 8),
              PrimaryButton(
                label: done ? 'Continue to Confirmation →' : 'Waiting for receiver...',
                onPressed: done ? () => context.pushReplacement('/feedback/${r.id}') : null,
              ),
            ]),
          ),
        ]);
      }),
    );
  }
}

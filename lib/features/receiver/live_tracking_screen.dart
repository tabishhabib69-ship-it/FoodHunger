import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/tracking_map.dart';

class LiveTrackingScreen extends ConsumerStatefulWidget {
  const LiveTrackingScreen({super.key, required this.requestId});
  final String requestId;
  @override
  ConsumerState<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends ConsumerState<LiveTrackingScreen> {
  bool _loading = false;

  Future<void> _received(PickupRequest r) async {
    setState(() => _loading = true);
    try {
      await ref.read(repoProvider).markReceived(r);
      if (!mounted) return;
      toast(context, 'Donation marked as received');
      context.pushReplacement('/feedback/${r.id}');
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reqAsync = ref.watch(requestProvider(widget.requestId));
    return Scaffold(
      appBar: AppBar(
        title: Text(ref.t('Live Food Tracking')),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
      ),
      body: reqAsync.body((r) {
        if (r == null) return const EmptyState('Request not found');
        final foodAsync = ref.watch(foodProvider(r.foodId));
        final food = foodAsync.valueOrNull;
        final closed = r.status == 'rejected' || r.status == 'expired' || r.status == 'cancelled';
        return Column(children: [
          if (closed)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.red.withOpacity(.1),
              child: Text('This request was ${r.status}', textAlign: TextAlign.center),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TrackingMap(
                donor: (food?.donorLat != null && food?.donorLng != null) ? LatLng(food!.donorLat!, food.donorLng!) : null,
                receiver: r.hasReceiverLocation ? LatLng(r.receiverLat!, r.receiverLng!) : null,
              ),
            ),
          ),
          if (food != null && (food.donorAddress ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Pickup from: ${food.donorAddress}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(
              label: ref.t('Mark as received'),
              loading: _loading,
              onPressed: (r.status == 'accepted') ? () => _received(r) : null,
            ),
          ),
        ]);
      }),
    );
  }
}

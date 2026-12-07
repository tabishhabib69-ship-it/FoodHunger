import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/geo.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/location_service.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/route_service.dart';
import '../chat/chat_button.dart';
import 'food_card.dart';
import 'tracking_map.dart';

/// Live pickup, for both sides. While the receiver has this screen open their
/// position is sent every few seconds; the donor watches it move.
class PickupTrackingScreen extends ConsumerStatefulWidget {
  const PickupTrackingScreen({super.key, required this.requestId});
  final String requestId;
  @override
  ConsumerState<PickupTrackingScreen> createState() => _PickupTrackingScreenState();
}

class _PickupTrackingScreenState extends ConsumerState<PickupTrackingScreen> {
  Timer? _timer;
  bool _pushing = false;
  bool _loading = false;
  String? _problem; // why my own position is not being shared
  Point? _mine;

  RouteInfo? _route;
  Point? _routeFrom;
  DateTime? _routeAt;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: AppConfig.locationPushSeconds), (_) => _share());
    WidgetsBinding.instance.addPostFrameCallback((_) => _share());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Receiver only, and only while the request is accepted.
  Future<void> _share() async {
    if (!mounted || _pushing) return;
    final repo = ref.read(repoProvider);
    final r = ref.read(requestProvider(widget.requestId)).valueOrNull;
    if (r == null || !r.isAccepted || r.receiverId != repo.uid) return;
    _pushing = true;
    String? problem;
    try {
      final p = await currentPosition();
      _mine = (p.latitude, p.longitude);
      try {
        await repo.pushLocation(r.id, p.latitude, p.longitude);
      } catch (_) {
        problem = 'No internet connection. Your position will be sent when it returns.';
      }
    } catch (e) {
      problem = errText(e);
    }
    _pushing = false;
    if (mounted) setState(() => _problem = problem);
  }

  /// Refetch the route only after real movement, to save API calls.
  void _updateRoute(Point from, Point to) {
    final last = _routeFrom;
    final stale = _routeAt == null || DateTime.now().difference(_routeAt!) > const Duration(seconds: 60);
    if (last != null && !stale && distanceKm(last.$1, last.$2, from.$1, from.$2) < 0.1) return;
    _routeFrom = from;
    _routeAt = DateTime.now();
    fetchRoute(from.$1, from.$2, to.$1, to.$2).then((r) {
      if (mounted) setState(() => _route = r);
    });
  }

  Future<void> _received(PickupRequest r) async {
    setState(() => _loading = true);
    final ok = await runAction(context, () => ref.read(repoProvider).markReceived(r.id), done: 'Donation marked as received'.tr);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      _timer?.cancel();
      context.pushReplacement('/feedback/${r.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(requestProvider(widget.requestId));
    final myId = ref.read(repoProvider).uid;
    final isDonor = async.valueOrNull?.donorId == myId;
    ref.listen(requestProvider(widget.requestId), (prev, next) {
      if (prev?.valueOrNull == null && next.valueOrNull != null) _share();
    });

    return AppPage(
      title: ref.t(isDonor ? 'Tracking Receiver' : 'Live Food Tracking'),
      maxWidth: 900,
      body: async.body((r) {
        if (r == null) return EmptyState('Request not found'.tr);
        final food = ref.watch(foodProvider(r.foodId)).valueOrNull;
        final live = r.isAccepted ? ref.watch(liveLocationProvider(r.id)).valueOrNull : null;
        final pickup = (food != null && food.hasLocation) ? (food.donorLat!, food.donorLng!) : null;
        final Point? receiver = live != null
            ? (live.lat, live.lng)
            : (!isDonor && _mine != null)
                ? _mine
                : (r.hasReceiverLocation ? (r.receiverLat!, r.receiverLng!) : null);

        if (r.isAccepted && pickup != null && receiver != null) _updateRoute(receiver, pickup);
        final route = r.isAccepted ? _route : null;

        final done = r.status == 'completed';
        final (Color color, IconData icon, String text) = done
            ? (AppColors.green, Icons.check_circle, isDonor ? 'Receiver has picked up'.tr : 'Food has been received!'.tr)
            : !r.isAccepted
                ? (AppColors.red, Icons.cancel, 'This request is {status}'.trf({'status': statusLabel(r.status)}))
                : !r.receiverConfirmed
                    ? (AppColors.orange, Icons.hourglass_top, 'Waiting for receiver to confirm location…'.tr)
                    : (AppColors.orange, Icons.directions_walk, isDonor ? 'Receiver is on the way…'.tr : 'Head to the pickup point'.tr);

        return Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: color.withValues(alpha: .12),
            child: Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
            ]),
          ),
          if (_problem != null && r.isAccepted && !isDonor)
            Material(
              color: AppColors.red.withValues(alpha: .08),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.location_off_outlined, color: AppColors.red),
                title: Text(_problem!.tr),
                trailing: Wrap(children: [
                  IconButton(tooltip: 'Retry'.tr, onPressed: _share, icon: const Icon(Icons.refresh)),
                  IconButton(tooltip: 'Settings'.tr, onPressed: Geolocator.openAppSettings, icon: const Icon(Icons.settings)),
                ]),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TrackingMap(pickup: pickup, receiver: receiver, route: route?.points ?? const []),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(children: [
                if (route != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      (route.estimated ? 'About {m} min • {d} (estimate)' : '{m} min • {d} by road')
                          .trf({'m': route.minutes, 'd': fmtKm(route.km)}),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                if (isDonor && r.isAccepted)
                  Text(
                    live == null
                        ? 'Live position appears when the receiver opens their tracking screen'.tr
                        : 'Position updated {ago}'.trf({'ago': timeAgo(live.at)}),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
                  ),
                AppCard(
                  child: Row(children: [
                    FoodThumb(food?.imageUrl),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.mealName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(food?.donorAddress ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                      ]),
                    ),
                    if (r.isAccepted || done) ChatButton(r.id),
                    if (r.isAccepted)
                      IconButton(
                        tooltip: 'Call'.tr,
                        onPressed: () => context.push('/chat/${r.id}?call=1'),
                        icon: const Icon(Icons.call_outlined, color: AppColors.orange),
                      ),
                  ]),
                ),
                if (done)
                  PrimaryButton(label: 'Give feedback'.tr, onPressed: () => context.pushReplacement('/feedback/${r.id}'))
                else if (!isDonor && r.isAccepted)
                  PrimaryButton(label: ref.t('Received'), icon: Icons.check, loading: _loading, onPressed: () => _received(r)),
                if (!isDonor && r.isAccepted && !r.receiverConfirmed)
                  TextButton(onPressed: () => context.push('/receiver-spot/${r.id}'), child: Text('Confirm your location'.tr)),
              ]),
            ),
          ),
        ]);
      }),
    );
  }
}

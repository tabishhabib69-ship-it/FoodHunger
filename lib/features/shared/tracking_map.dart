import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import 'map_guard.dart';

typedef Point = (double lat, double lng);

/// Pickup point (green), receiver (red) and the route between them.
class TrackingMap extends StatefulWidget {
  const TrackingMap({super.key, this.pickup, this.receiver, this.route = const []});
  final Point? pickup;
  final Point? receiver;
  final List<List<double>> route;

  @override
  State<TrackingMap> createState() => _TrackingMapState();
}

class _TrackingMapState extends State<TrackingMap> {
  GoogleMapController? _map;

  LatLng _ll(Point p) => LatLng(p.$1, p.$2);

  void _fit() {
    final map = _map;
    final a = widget.pickup, b = widget.receiver;
    if (map == null) return;
    if (a != null && b != null && a != b) {
      map.animateCamera(CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(a.$1 < b.$1 ? a.$1 : b.$1, a.$2 < b.$2 ? a.$2 : b.$2),
          northeast: LatLng(a.$1 > b.$1 ? a.$1 : b.$1, a.$2 > b.$2 ? a.$2 : b.$2),
        ),
        48,
      ));
    } else if ((b ?? a) != null) {
      map.animateCamera(CameraUpdate.newLatLng(_ll((b ?? a)!)));
    }
  }

  @override
  void didUpdateWidget(TrackingMap old) {
    super.didUpdateWidget(old);
    if (old.receiver != widget.receiver || old.pickup != widget.pickup) _fit();
  }

  @override
  void dispose() {
    _map?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MapGuard(builder: (_) {
      final pickup = widget.pickup, receiver = widget.receiver;
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
              target: _ll(pickup ?? receiver ?? (AppConfig.defaultLat, AppConfig.defaultLng)), zoom: 13),
          onMapCreated: (c) {
            _map = c;
            WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
          },
          markers: {
            if (pickup != null)
              Marker(
                markerId: const MarkerId('pickup'),
                position: _ll(pickup),
                infoWindow: InfoWindow(title: 'Pickup point'.tr),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
              ),
            if (receiver != null)
              Marker(
                markerId: const MarkerId('receiver'),
                position: _ll(receiver),
                infoWindow: InfoWindow(title: 'Receiver'.tr),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
              ),
          },
          polylines: {
            if (widget.route.length > 1)
              Polyline(
                polylineId: const PolylineId('route'),
                points: [for (final p in widget.route) LatLng(p[0], p[1])],
                color: AppColors.blue,
                width: 5,
              ),
          },
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
        ),
      );
    });
  }
}

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants.dart';

/// Map showing the donor's spot (green) and the receiver (red).
class TrackingMap extends StatelessWidget {
  const TrackingMap({super.key, this.donor, this.receiver});
  final LatLng? donor;
  final LatLng? receiver;

  @override
  Widget build(BuildContext context) {
    final points = [if (donor != null) donor!, if (receiver != null) receiver!];
    LatLng centre = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
    if (points.length == 1) centre = points.first;
    if (points.length == 2) {
      centre = LatLng((points[0].latitude + points[1].latitude) / 2, (points[0].longitude + points[1].longitude) / 2);
    }
    final markers = <Marker>{
      if (donor != null)
        Marker(
          markerId: const MarkerId('donor'),
          position: donor!,
          infoWindow: const InfoWindow(title: 'Hunger spot (donor)'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
      if (receiver != null)
        Marker(
          markerId: const MarkerId('receiver'),
          position: receiver!,
          infoWindow: const InfoWindow(title: 'Receiver'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: GoogleMap(
        key: ValueKey('${centre.latitude},${centre.longitude}'),
        initialCameraPosition: CameraPosition(target: centre, zoom: points.length == 2 ? 14 : 15),
        markers: markers,
        zoomControlsEnabled: true,
        myLocationButtonEnabled: false,
        mapToolbarEnabled: false,
      ),
    );
  }
}

class MapLegend extends StatelessWidget {
  const MapLegend({super.key, required this.receiverLabel});
  final String receiverLabel;
  @override
  Widget build(BuildContext context) => Row(children: [
        const Icon(Icons.circle, size: 10, color: AppColors.green),
        const SizedBox(width: 4),
        const Text('Your Hunger Spot', style: TextStyle(fontSize: 12)),
        const SizedBox(width: 16),
        const Icon(Icons.circle, size: 10, color: AppColors.red),
        const SizedBox(width: 4),
        Text(receiverLabel, style: const TextStyle(fontSize: 12)),
      ]);
}

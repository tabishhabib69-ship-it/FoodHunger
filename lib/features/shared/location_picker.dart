import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants.dart';
import '../../core/geo.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/geocoding_service.dart';
import '../../data/location_service.dart';
import 'map_guard.dart';

/// Search / tap / GPS to pin a spot. The confirm button stays disabled until
/// the user has really chosen one; the default map centre is never saved.
class LocationPicker extends StatefulWidget {
  const LocationPicker({super.key, required this.onConfirm, this.initial, this.buttonLabel, this.confirmedText, this.geocoding});
  final LatLng? initial;
  final String? buttonLabel;
  final String? confirmedText;
  final GeocodingService? geocoding;
  final Future<void> Function(LatLng pos, String address) onConfirm;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  late final _geo = widget.geocoding ?? GeocodingService();
  GoogleMapController? _map;
  final _search = TextEditingController();
  LatLng? _pin;
  String _address = '';
  bool _busy = false;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    if (i != null && isRealPoint(i.latitude, i.longitude)) {
      _pin = i;
      _confirmed = true;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _map?.dispose();
    super.dispose();
  }

  Future<void> _setPin(LatLng pos) async {
    if (!mounted) return;
    setState(() {
      _pin = pos;
      _address = '';
      _confirmed = false;
    });
    _map?.animateCamera(CameraUpdate.newLatLngZoom(pos, 16));
    final a = await _geo.reverse(pos.latitude, pos.longitude);
    if (mounted && _pin == pos) setState(() => _address = a);
  }

  Future<void> _gps() => runAction(context, () async {
        final p = await currentPosition();
        await _setPin(LatLng(p.latitude, p.longitude));
      });

  Future<void> _doSearch() async {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    await runAction(context, () async {
      final r = await _geo.search(q);
      if (r == null) throw Exception('Location not found');
      await _setPin(LatLng(r.lat, r.lng));
    });
  }

  Future<void> _confirm() async {
    final pin = _pin!;
    setState(() => _busy = true);
    final ok = await runAction(
        context,
        () => widget.onConfirm(
            pin, _address.isNotEmpty ? _address : '${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)}'));
    if (mounted) {
      setState(() {
        _busy = false;
        _confirmed = ok;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pin = _pin;
    final status = _confirmed
        ? (widget.confirmedText ?? 'Your spot has been confirmed'.tr)
        : pin == null
            ? 'Tap the map, search, or use your location to pin a spot'.tr
            : (_address.isNotEmpty ? _address : '${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)}');
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Row(children: [
          Expanded(child: VoiceTextField(controller: _search, label: 'Search location'.tr, onSubmitted: (_) => _doSearch())),
          IconButton(tooltip: 'Search'.tr, onPressed: _doSearch, icon: const Icon(Icons.search, color: AppColors.orange)),
          IconButton(tooltip: 'My location'.tr, onPressed: _gps, icon: const Icon(Icons.my_location, color: AppColors.orange)),
        ]),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MapGuard(
            message: 'Map is not available. Use the location button to pin where you are.'.tr,
            builder: (_) => ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                    target: pin ?? const LatLng(AppConfig.defaultLat, AppConfig.defaultLng), zoom: pin == null ? 11 : 15),
                onMapCreated: (c) => _map = c,
                markers: {if (pin != null) Marker(markerId: const MarkerId('spot'), position: pin)},
                onTap: _setPin,
                myLocationButtonEnabled: false,
                mapToolbarEnabled: false,
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(children: [
          Text(status, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
          const SizedBox(height: 8),
          PrimaryButton(label: widget.buttonLabel ?? 'Confirm spot'.tr, loading: _busy, onPressed: pin == null ? null : _confirm),
        ]),
      ),
    ]);
  }
}

/// Full-screen picker used for group areas and event venues.
Future<({double lat, double lng, String address})?> pickLocation(BuildContext context, {double? lat, double? lng}) =>
    Navigator.of(context).push<({double lat, double lng, String address})>(MaterialPageRoute(
      builder: (ctx) => AppPageLocation(lat: lat, lng: lng),
    ));

class AppPageLocation extends StatelessWidget {
  const AppPageLocation({super.key, this.lat, this.lng});
  final double? lat, lng;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Choose on map'.tr)),
        body: SafeArea(
          child: LocationPicker(
            initial: lat == null || lng == null ? null : LatLng(lat!, lng!),
            buttonLabel: 'Use this spot'.tr,
            confirmedText: ' ',
            onConfirm: (pos, address) async =>
                Navigator.of(context).pop((lat: pos.latitude, lng: pos.longitude, address: address)),
          ),
        ),
      );
}

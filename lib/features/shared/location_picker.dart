import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants.dart';
import '../../core/widgets.dart';

/// Map where the user searches / taps / uses GPS to pin a spot, then confirms.
class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    required this.onConfirm,
    this.initial,
    this.buttonLabel = 'Confirm spot',
    this.confirmedText,
  });
  final LatLng? initial;
  final String buttonLabel;
  final String? confirmedText;
  final Future<void> Function(LatLng pos, String address) onConfirm;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  GoogleMapController? _map;
  final _search = TextEditingController();
  late LatLng _pos;
  String _address = '';
  bool _saving = false;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    _confirmed = widget.initial != null;
    _pos = widget.initial ?? const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
    if (widget.initial == null) _locate(silent: true);
  }

  @override
  void dispose() {
    _search.dispose();
    _map?.dispose();
    super.dispose();
  }

  Future<void> _locate({bool silent = false}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!silent && mounted) toast(context, 'Please turn on location services', error: true);
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (!silent && mounted) toast(context, 'Location permission denied', error: true);
        return;
      }
      final p = await Geolocator.getCurrentPosition();
      await _setPos(LatLng(p.latitude, p.longitude));
    } catch (e) {
      if (!silent && mounted) toast(context, errText(e), error: true);
    }
  }

  Future<void> _setPos(LatLng pos) async {
    setState(() {
      _pos = pos;
      _confirmed = false;
    });
    _map?.animateCamera(CameraUpdate.newLatLngZoom(pos, 16));
    try {
      final pm = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (pm.isNotEmpty && mounted) {
        final m = pm.first;
        setState(() => _address =
            [m.street, m.subLocality, m.locality].where((e) => e != null && e.isNotEmpty).join(', '));
      }
    } catch (_) {
      // reverse geocoding is optional
    }
  }

  Future<void> _doSearch() async {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    try {
      final res = await locationFromAddress(q);
      if (res.isEmpty) throw Exception('Location not found');
      await _setPos(LatLng(res.first.latitude, res.first.longitude));
    } catch (e) {
      if (mounted) toast(context, 'Could not find "$q"', error: true);
    }
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      final addr = _address.isNotEmpty ? _address : '${_pos.latitude.toStringAsFixed(5)}, ${_pos.longitude.toStringAsFixed(5)}';
      await widget.onConfirm(_pos, addr);
      if (mounted) setState(() => _confirmed = true);
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Row(children: [
          Expanded(child: VoiceTextField(controller: _search, label: 'Search location (e.g. Rawalpindi)', onSubmitted: (_) => _doSearch())),
          const SizedBox(width: 6),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: AppColors.orange),
            onPressed: _doSearch,
            icon: const Icon(Icons.search),
          ),
          IconButton(onPressed: () => _locate(), icon: const Icon(Icons.my_location, color: AppColors.orange)),
        ]),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: _pos, zoom: 15),
              onMapCreated: (c) => _map = c,
              markers: {Marker(markerId: const MarkerId('spot'), position: _pos)},
              onTap: _setPos,
              zoomControlsEnabled: true,
              myLocationButtonEnabled: false,
              mapToolbarEnabled: false,
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(children: [
          Text(
            _confirmed ? (widget.confirmedText ?? '• Your spot has been confirmed •') : (_address.isEmpty ? 'Tap the map to pin your spot' : _address),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
          ),
          const SizedBox(height: 8),
          PrimaryButton(label: widget.buttonLabel, loading: _saving, onPressed: _confirm),
        ]),
      ),
    ]);
  }
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart' as native;
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/l10n.dart';

/// Address search and reverse lookup. Android/iOS use the device geocoder,
/// web calls the Google Geocoding API.
class GeocodingService {
  Future<({double lat, double lng})?> search(String query) async {
    if (!kIsWeb) {
      final r = await native.locationFromAddress(query);
      return r.isEmpty ? null : (lat: r.first.latitude, lng: r.first.longitude);
    }
    final results = await _web({'address': query});
    if (results.isEmpty) return null;
    final loc = results.first['geometry']['location'] as Map<String, dynamic>;
    return (lat: (loc['lat'] as num).toDouble(), lng: (loc['lng'] as num).toDouble());
  }

  /// Human readable address, or '' when it cannot be looked up.
  Future<String> reverse(double lat, double lng) async {
    try {
      if (!kIsWeb) {
        final pm = await native.placemarkFromCoordinates(lat, lng);
        if (pm.isEmpty) return '';
        final m = pm.first;
        return [m.street, m.subLocality, m.locality].where((e) => e != null && e.isNotEmpty).join(', ');
      }
      final results = await _web({'latlng': '$lat,$lng'});
      return results.isEmpty ? '' : results.first['formatted_address'] as String;
    } catch (_) {
      return '';
    }
  }

  Future<List<dynamic>> _web(Map<String, String> params) async {
    if (AppConfig.mapsKey.isEmpty) throw Exception('Address search needs a Google Maps key. Use "My location" instead.');
    final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json',
        {...params, 'key': AppConfig.mapsKey, 'language': currentLang});
    final body = jsonDecode((await http.get(uri)).body) as Map<String, dynamic>;
    final status = body['status'] as String?;
    if (status == 'ZERO_RESULTS') return const [];
    if (status != 'OK') throw Exception('Address lookup failed: $status');
    return body['results'] as List<dynamic>;
  }
}

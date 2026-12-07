import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/geo.dart';

class RouteInfo {
  const RouteInfo({required this.km, required this.minutes, required this.points, required this.estimated});
  final double km;
  final int minutes;
  final List<List<double>> points; // [lat, lng]
  final bool estimated;
}

/// Straight line and an average speed; always labelled as an estimate in the UI.
RouteInfo straightLineRoute(double lat1, double lng1, double lat2, double lng2) {
  final km = distanceKm(lat1, lng1, lat2, lng2);
  return RouteInfo(
    km: km,
    minutes: (km / AppConfig.fallbackSpeedKmh * 60).ceil(),
    points: [
      [lat1, lng1],
      [lat2, lng2]
    ],
    estimated: true,
  );
}

/// Google Routes API (it allows browser calls, unlike the Directions API).
Future<RouteInfo> fetchRoute(double lat1, double lng1, double lat2, double lng2, {http.Client? client}) async {
  final fallback = straightLineRoute(lat1, lng1, lat2, lng2);
  if (AppConfig.mapsKey.isEmpty && client == null) return fallback;
  Map<String, dynamic> point(double lat, double lng) => {
        'location': {
          'latLng': {'latitude': lat, 'longitude': lng}
        }
      };
  try {
    final post = client?.post ?? http.post;
    final res = await post(
      Uri.parse('https://routes.googleapis.com/directions/v2:computeRoutes'),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': AppConfig.mapsKey,
        'X-Goog-FieldMask': 'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline',
      },
      body: jsonEncode({'origin': point(lat1, lng1), 'destination': point(lat2, lng2), 'travelMode': 'DRIVE'}),
    ).timeout(const Duration(seconds: 8));
    final route = ((jsonDecode(res.body) as Map<String, dynamic>)['routes'] as List).first as Map<String, dynamic>;
    final seconds = int.parse((route['duration'] as String).replaceAll('s', ''));
    return RouteInfo(
      km: (route['distanceMeters'] as num) / 1000,
      minutes: (seconds / 60).ceil(),
      points: decodePolyline(route['polyline']['encodedPolyline'] as String),
      estimated: false,
    );
  } catch (_) {
    return fallback;
  }
}

/// Pure location / time helpers (unit tested).
library;

import 'dart:math' as math;

import 'constants.dart';

/// True for a point a person actually chose (not missing, not the default map centre).
bool isRealPoint(double? lat, double? lng) =>
    lat != null &&
    lng != null &&
    !((lat - AppConfig.defaultLat).abs() < 0.00001 && (lng - AppConfig.defaultLng).abs() < 0.00001);

/// Haversine distance, same formula as the database function distance_km().
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  double rad(double d) => d * math.pi / 180;
  final a = math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(rad(lng2 - lng1) / 2), 2);
  return 2 * 6371 * math.asin(math.min(1, math.sqrt(a)));
}

/// Returns an English message key, or null when the times are acceptable.
String? checkFoodTimes(DateTime cooked, DateTime expiry, {DateTime? now}) {
  final n = now ?? DateTime.now();
  if (cooked.isAfter(n.add(const Duration(minutes: 1)))) return 'Cooked time cannot be in the future';
  if (cooked.isBefore(n.subtract(const Duration(hours: AppConfig.maxCookedAgeHours)))) {
    return 'Food cooked more than 24 hours ago cannot be donated';
  }
  if (!expiry.isAfter(cooked)) return 'Expiry time must be after cooked time';
  if (!expiry.isAfter(n)) return 'Expiry time must be in the future';
  return null;
}

/// Google encoded polyline -> list of [lat, lng].
List<List<double>> decodePolyline(String encoded) {
  final out = <List<double>>[];
  var i = 0, lat = 0, lng = 0;
  int next() {
    var shift = 0, result = 0, b = 0;
    do {
      b = encoded.codeUnitAt(i++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    return (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
  }

  while (i < encoded.length) {
    lat += next();
    lng += next();
    out.add([lat / 1e5, lng / 1e5]);
  }
  return out;
}

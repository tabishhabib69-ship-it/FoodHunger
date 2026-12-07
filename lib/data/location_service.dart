import 'package:geolocator/geolocator.dart';

/// Current GPS position, with a readable reason when it is not available.
Future<Position> currentPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) throw Exception('Please turn on location services');
  var perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
  if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
    throw Exception('Location permission denied');
  }
  return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
}

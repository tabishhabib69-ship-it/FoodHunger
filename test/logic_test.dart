import 'package:flutter_test/flutter_test.dart';
import 'package:smart_food_waste_app/core/constants.dart';
import 'package:smart_food_waste_app/core/geo.dart';
import 'package:smart_food_waste_app/data/models.dart';
import 'package:smart_food_waste_app/data/route_service.dart';
import 'package:smart_food_waste_app/features/receiver/receive_tab.dart';

FoodPost food(String id, double? lat, {String status = 'pending', int hours = 2}) => FoodPost(
    id: id,
    donorId: 'd',
    donorName: 'D',
    mealName: id,
    mealType: 'Lunch',
    category: 'Veg',
    quantity: 1,
    cookedTime: DateTime.now(),
    expiryTime: DateTime.now().add(Duration(hours: hours)),
    status: status,
    createdAt: DateTime.now(),
    donorLat: lat,
    donorLng: lat == null ? null : 67.0);

void main() {
  test('distance: one degree of latitude is about 111 km', () {
    expect(distanceKm(24, 67, 25, 67), closeTo(111.2, 0.5));
    expect(isRealPoint(AppConfig.defaultLat, AppConfig.defaultLng), isFalse);
    expect(isRealPoint(null, 67), isFalse);
  });

  test('receivers only see available food within the limit, nearest first', () {
    final list = nearbyFoods([
      food('far', 24.2), // about 22 km
      food('near', 24.01),
      food('mid', 24.05),
      food('expired', 24.0, hours: -1),
      food('taken', 24.0, status: 'accepted'),
      food('nowhere', null),
    ], (lat: 24.0, lng: 67.0), 10);
    expect(list.map((e) => e.$1.id), ['near', 'mid']);
  });

  test('without a map key the route is a straight-line estimate', () {
    final r = straightLineRoute(24.0, 67.0, 24.1, 67.0);
    expect(r.estimated, isTrue);
    expect(r.km, closeTo(11.1, 0.2));
  });
}

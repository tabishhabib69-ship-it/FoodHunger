import 'package:flutter_test/flutter_test.dart';
import 'package:smart_food_waste_app/data/models.dart';

void main() {
  test('FoodPost computes expired status', () {
    final f = FoodPost.fromMap({
      'id': '1',
      'donor_id': 'd',
      'meal_name': 'Rice',
      'quantity': 3,
      'cooked_time': DateTime.now().subtract(const Duration(hours: 5)).toUtc().toIso8601String(),
      'expiry_time': DateTime.now().subtract(const Duration(hours: 1)).toUtc().toIso8601String(),
      'status': 'pending',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    expect(f.effectiveStatus, 'expired');
    expect(f.isAvailable, false);
  });
}

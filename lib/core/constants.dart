import 'package:flutter/material.dart';

class AppConfig {
  // Supabase project: FoodDonation (anon/publishable key is safe to ship in the app)
  static const supabaseUrl = 'https://ufuslqeiqsxdrclomswl.supabase.co';
  static const supabaseAnonKey = 'sb_publishable_4dHcd5a6eYScqTHnH5h1Gg_UcK1OdxY';

  /// Donor has this many seconds to answer a request (video: 2 minute timer)
  static const requestTimeoutSeconds = 120;

  /// Default map centre (Wah Cantt, Pakistan)
  static const defaultLat = 33.7715;
  static const defaultLng = 72.7511;
}

class AppColors {
  static const orange = Color(0xFFF7941D);
  static const deepOrange = Color(0xFFE65100);
  static const cream = Color(0xFFFFF8F0);
  static const green = Color(0xFF4CAF50);
  static const red = Color(0xFFE53935);
  static const blue = Color(0xFF2196F3);
  static const purple = Color(0xFF8E4EC6);
  static const textDark = Color(0xFF222222);
  static const textGrey = Color(0xFF8A8A8A);
  static const border = Color(0xFFFFE0B2);
}

const mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snacks', 'Dessert'];
const userTypes = ['Household', 'Family', 'Individual', 'Bakery', 'Restaurant', 'Event', 'Organization'];
const awarenessCategories = ['Tip', 'Fact', 'Campaign', 'Success Story'];
const awarenessAudiences = ['All', 'Donors', 'Receivers'];
const reportReasons = [
  'Spam or misleading content',
  'Inappropriate or offensive content',
  'Violation of community guidelines',
];

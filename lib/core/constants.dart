import 'package:flutter/material.dart';

class AppConfig {
  // Supabase project: FoodDonation (anon/publishable key is safe to ship in the app)
  static const supabaseUrl = 'https://ufuslqeiqsxdrclomswl.supabase.co';
  static const supabaseAnonKey = 'sb_publishable_4dHcd5a6eYScqTHnH5h1Gg_UcK1OdxY';

  /// Google Maps / Geocoding / Routes key: --dart-define=MAPS_API_KEY=...
  static const mapsKey = String.fromEnvironment('MAPS_API_KEY');

  /// Deep link used by the password reset email on Android and iOS.
  static const mobileResetRedirect = 'reserveapp://reset-callback';

  /// Donor has this many seconds to answer a request (video: 2 minute timer)
  /// In-app calls. STUN is free; a TURN server is needed on strict networks:
  /// --dart-define=TURN_URL=turn:host:3478 TURN_USER=.. TURN_PASS=..
  static const turnUrl = String.fromEnvironment('TURN_URL');
  static const turnUser = String.fromEnvironment('TURN_USER');
  static const turnPass = String.fromEnvironment('TURN_PASS');
  static List<Map<String, String>> get iceServers => [
        {'urls': 'stun:stun.l.google.com:19302'},
        if (turnUrl.isNotEmpty) {'urls': turnUrl, 'username': turnUser, 'credential': turnPass},
      ];

  static const requestTimeoutSeconds = 120;

  /// Receivers see and request food only inside this radius (also enforced in the database).
  static const maxPickupKm = 10.0;

  static const maxCookedAgeHours = 24;
  static const locationPushSeconds = 7;
  static const fallbackSpeedKmh = 25.0;

  /// Map view centre before anything is chosen (Wah Cantt). Never saved as a location.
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
  'Safety concern',
  'Other',
];

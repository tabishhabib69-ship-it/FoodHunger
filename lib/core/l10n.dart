import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current UI language: 'en' or 'ur' (Urdu, RTL).
final langProvider = StateProvider<String>((ref) => 'en');

/// Usage inside any ConsumerWidget:  Text(ref.t('Home'))
/// The English text itself is the key; if no Urdu translation exists the
/// English text is shown.
extension TrX on WidgetRef {
  String t(String key) => Strings.of(watch(langProvider), key);
}

class Strings {
  static String of(String lang, String key) => lang == 'ur' ? (_ur[key] ?? key) : key;

  static const Map<String, String> _ur = {
    'Home': 'ہوم',
    'Donate': 'عطیہ',
    'Receive': 'وصول کریں',
    'Hungerspot': 'بھوک مرکز',
    'Community': 'کمیونٹی',
    'Hello': 'السلام علیکم',
    'Login': 'لاگ ان',
    'Register': 'رجسٹر',
    'Register Now': 'ابھی رجسٹر کریں',
    'Email': 'ای میل',
    'Password': 'پاس ورڈ',
    'Remember Me': 'مجھے یاد رکھیں',
    'Forgot Password?': 'پاس ورڈ بھول گئے؟',
    'Logout': 'لاگ آؤٹ',
    'Skip': 'چھوڑیں',
    'Next': 'آگے',
    'Get Started': 'شروع کریں',
    'Post Food': 'کھانا پوسٹ کریں',
    'Save Food Donation': 'عطیہ محفوظ کریں',
    'My Donations': 'میرے عطیات',
    'Expired Food': 'زائد المیعاد کھانا',
    'Incoming Requests': 'آنے والی درخواستیں',
    'Active Donations': 'فعال عطیات',
    'Live Events': 'لائیو ایونٹس',
    'Request food': 'کھانا طلب کریں',
    'Confirm Request': 'درخواست کی تصدیق کریں',
    'Confirm spot': 'جگہ کی تصدیق کریں',
    'Mark as received': 'موصول ہو گیا',
    'Feedback': 'رائے',
    'Submit testimonial': 'رائے جمع کریں',
    'Notifications': 'اطلاعات',
    'Explore': 'ایکسپلور',
    'Groups': 'گروپس',
    'Events': 'ایونٹس',
    'New Group': 'نیا گروپ',
    'My Groups': 'میرے گروپس',
    'Open Chat': 'چیٹ کھولیں',
    'My Community Events': 'میرے کمیونٹی ایونٹس',
    'My Events': 'میرے ایونٹس',
    'Upcoming': 'آنے والے',
    'Past Events': 'گزشتہ ایونٹس',
    'Leave Event': 'ایونٹ چھوڑیں',
    'Registered': 'رجسٹرڈ',
    'Expired': 'میعاد ختم',
    'Joined': 'شامل',
    'Awareness & Advocacy': 'آگاہی اور وکالت',
    'Tracking Receiver': 'وصول کنندہ کی ٹریکنگ',
    'Live Food Tracking': 'لائیو ٹریکنگ',
    'Waiting for donor to accept your request': 'عطیہ دہندہ کی منظوری کا انتظار',
    'Your request has been accepted!': 'آپ کی درخواست قبول ہو گئی!',
    'Food has been received!': 'کھانا موصول ہو گیا!',
    'No requests yet': 'ابھی کوئی درخواست نہیں',
    'Admin Panel': 'ایڈمن پینل',
    'User Management': 'صارفین کا انتظام',
    'Reports & Analytics': 'رپورٹس اور تجزیہ',
    'Red Flags & Reports': 'شکایات اور رپورٹس',
    'Awareness Posts': 'آگاہی پوسٹس',
    'Block': 'بلاک',
    'Unblock': 'ان بلاک',
    'Search': 'تلاش',
    'Cancel': 'منسوخ',
    'Save': 'محفوظ کریں',
    'Add': 'شامل کریں',
    'Accept': 'قبول کریں',
    'Decline': 'مسترد کریں',
  };
}

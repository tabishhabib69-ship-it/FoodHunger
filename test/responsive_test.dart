// Lays every screen out at the required widths, in English and Urdu, with text
// scale 1.3, and fails on any layout error (RenderFlex overflow included).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_food_waste_app/core/l10n.dart';
import 'package:smart_food_waste_app/core/theme.dart';
import 'package:smart_food_waste_app/data/models.dart';
import 'package:smart_food_waste_app/data/providers.dart';
import 'package:smart_food_waste_app/data/repo.dart';
import 'package:smart_food_waste_app/features/admin/admin_home.dart';
import 'package:smart_food_waste_app/features/admin/awareness_manage_screen.dart';
import 'package:smart_food_waste_app/features/admin/red_flags_screen.dart';
import 'package:smart_food_waste_app/features/admin/reports_analytics_screen.dart';
import 'package:smart_food_waste_app/features/admin/user_management_screen.dart';
import 'package:smart_food_waste_app/features/auth/login_screen.dart';
import 'package:smart_food_waste_app/features/auth/new_password_screen.dart';
import 'package:smart_food_waste_app/features/auth/onboarding_screen.dart';
import 'package:smart_food_waste_app/features/auth/register_screen.dart';
import 'package:smart_food_waste_app/features/awareness/awareness_screen.dart';
import 'package:smart_food_waste_app/features/chat/request_chat_screen.dart';
import 'package:smart_food_waste_app/features/community/create_event_screen.dart';
import 'package:smart_food_waste_app/features/community/event_detail_screen.dart';
import 'package:smart_food_waste_app/features/community/event_register_screen.dart';
import 'package:smart_food_waste_app/features/community/event_registrations_screen.dart';
import 'package:smart_food_waste_app/features/community/events_tab.dart';
import 'package:smart_food_waste_app/features/community/explore_tab.dart';
import 'package:smart_food_waste_app/features/community/group_chat_screen.dart';
import 'package:smart_food_waste_app/features/community/group_form_screen.dart';
import 'package:smart_food_waste_app/features/community/group_info_screen.dart';
import 'package:smart_food_waste_app/features/community/groups_tab.dart';
import 'package:smart_food_waste_app/features/community/my_events_screen.dart';
import 'package:smart_food_waste_app/features/donor/edit_food_screen.dart';
import 'package:smart_food_waste_app/features/donor/expired_food_screen.dart';
import 'package:smart_food_waste_app/features/donor/incoming_requests_screen.dart';
import 'package:smart_food_waste_app/features/donor/my_donations_screen.dart';
import 'package:smart_food_waste_app/features/donor/review_request_screen.dart';
import 'package:smart_food_waste_app/features/receiver/receiver_spot_screen.dart';
import 'package:smart_food_waste_app/features/receiver/waiting_screen.dart';
import 'package:smart_food_waste_app/features/shared/donation_detail_screen.dart';
import 'package:smart_food_waste_app/features/shared/feedback_list_screen.dart';
import 'package:smart_food_waste_app/features/shared/feedback_screen.dart';
import 'package:smart_food_waste_app/features/shared/notifications_screen.dart';
import 'package:smart_food_waste_app/features/shared/pickup_tracking_screen.dart';
import 'package:smart_food_waste_app/features/shared/profile_screen.dart';
import 'package:smart_food_waste_app/features/shell/main_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const sizes = [
  Size(360, 740), Size(412, 915), Size(600, 960), Size(768, 1024), Size(1024, 1366), Size(1440, 900),
  Size(740, 360), Size(915, 412), // landscape
  Size(360, 3200), Size(1024, 3200), // tall, so lazy lists build everything
];

const longName = 'Chicken Biryani with Raita and Salad for the whole neighbourhood';
const longAddress = 'House 123, Street 45, Block C, Gulshan-e-Iqbal, Karachi, Sindh, Pakistan';

final now = DateTime.now();
final inOneDay = now.add(const Duration(days: 1));

Profile profile(String role) => Profile(
    id: role == 'donor' ? 'd1' : 'r1',
    fullName: 'Muhammad Abdul Rehman Siddiqui',
    email: 'a.very.long.address@example-organisation.org',
    phone: '03001234567',
    address: longAddress,
    role: role,
    userType: 'Restaurant',
    spotAddress: longAddress,
    lat: 24.86,
    lng: 67.01);

FoodPost food(String id, String status, {int hours = 5}) => FoodPost(
    id: id,
    donorId: 'd1',
    donorName: 'Muhammad Abdul Rehman Siddiqui',
    mealName: longName,
    mealType: 'Lunch',
    category: 'Non-Veg',
    quantity: 250,
    cookedTime: now.subtract(const Duration(hours: 1)),
    expiryTime: now.add(Duration(hours: hours)),
    status: status,
    createdAt: now,
    receiverId: 'r1',
    receiverName: 'Fatima Zahra Welfare Organisation',
    donorLat: 24.87,
    donorLng: 67.02,
    donorAddress: longAddress);

PickupRequest request(String id, String status) => PickupRequest(
    id: id,
    foodId: 'f1',
    donorId: 'd1',
    receiverId: 'r1',
    status: status,
    mealName: longName,
    receiverName: 'Fatima Zahra Welfare Organisation',
    receiverAddress: longAddress,
    pickupMethod: 'self',
    createdAt: now,
    expiresAt: now.add(const Duration(seconds: 100)),
    receiverConfirmed: status == 'accepted',
    receiverLat: 24.85,
    receiverLng: 67.0,
    distance: 9.7);

final foods = [food('f1', 'pending'), food('f2', 'accepted'), food('f3', 'received'), food('f4', 'pending', hours: -1)];
final requests = [request('q1', 'accepted'), request('q2', 'pending'), request('q3', 'received')];
final group = GroupM(
    id: 'g1', name: longName, description: longAddress, isPublic: false, creatorId: 'd1', createdAt: now);
final messages = [
  ChatMessage(id: 'm1', senderId: 'd1', senderName: 'Muhammad Abdul Rehman', body: longAddress, createdAt: now),
  ChatMessage(id: 'm2', senderId: 'r1', senderName: 'Fatima', kind: 'voice', mediaPath: 'x', durationMs: 61000, createdAt: now),
];
final event = EventM(
    id: 'e1',
    title: longName,
    description: '$longAddress $longAddress',
    eventDate: inOneDay,
    location: longAddress,
    organizerName: 'Fatima Zahra Welfare Organisation',
    creatorId: 'd1',
    lat: 24.86,
    lng: 67.01,
    capacity: 100,
    registered: 99);

/// A signed-in user without a server: only [uid] differs from the real repo.
class FakeRepo extends Repo {
  FakeRepo(super.db, this.uid);
  @override
  final String uid;
}

final client = SupabaseClient('http://127.0.0.1:1', 'test', authOptions: const AuthClientOptions(autoRefreshToken: false));

List<Override> overrides(String role, int tab) => [
      supabaseProvider.overrideWithValue(client),
      repoProvider.overrideWithValue(FakeRepo(client, profile(role).id)),
      authStateProvider.overrideWith((ref) => const Stream.empty()),
      shellTabProvider.overrideWith((ref) => tab),
      profileProvider.overrideWith((ref) => profile(role)),
      originProvider.overrideWith((ref) => (lat: 24.86, lng: 67.01)),
      allFoodsProvider.overrideWith((ref) => Stream.value(foods)),
      myFoodsProvider.overrideWith((ref) => Stream.value(foods)),
      foodProvider.overrideWith((ref, id) => Stream.value(foods.first)),
      donorRequestsProvider.overrideWith((ref) => Stream.value(requests)),
      receiverRequestsProvider.overrideWith((ref) => Stream.value(requests)),
      requestProvider.overrideWith((ref, id) => Stream.value(requests.firstWhere((r) => r.id == id))),
      contactProvider.overrideWith((ref, id) => const Contact(
          userId: 'r1', name: 'Fatima Zahra Welfare Organisation', phone: '03001234567', rating: 4.5, ratingCount: 120)),
      liveLocationProvider.overrideWith((ref, id) => Stream.value((lat: 24.85, lng: 67.0, at: now))),
      requestMessagesProvider.overrideWith((ref, id) => Stream.value(messages)),
      notificationsProvider.overrideWith((ref) => Stream.value([
            AppNotification(
                id: 'n1', userId: 'd1', title: 'New food request', body: 'Fatima requested $longName', type: 'info', isRead: false, createdAt: now),
          ])),
      groupsProvider.overrideWith((ref) => Stream.value([group])),
      groupMembersProvider.overrideWith(
          (ref) => Stream.value(const [GroupMember('g1', 'd1', 'owner'), GroupMember('g1', 'r1', 'member')])),
      joinRequestsProvider.overrideWith((ref) => Stream.value(const [JoinRequest('j1', 'g1', 'x1', 'request', 'pending')])),
      groupMessagesProvider.overrideWith((ref, id) => Stream.value(messages)),
      eventsProvider.overrideWith((ref) => Stream.value([event])),
      myEventIdsProvider.overrideWith((ref) => Stream.value({'e1'})),
      postsProvider.overrideWith((ref) => [
            {
              'id': 'p1',
              'author_id': 'd1',
              'author_name': 'Muhammad Abdul Rehman Siddiqui',
              'content': '$longAddress $longName',
              'created_at': now.toIso8601String(),
              'post_likes': [],
              'post_comments': [],
            }
          ]),
      feedbackProvider.overrideWith((ref) => [
            FeedbackM(id: 'b1', name: 'Fatima Zahra', rating: 5, message: longAddress, createdAt: now, fromUser: 'r1', toUser: 'd1'),
          ]),
      awarenessProvider.overrideWith((ref) => Stream.value([
            AwarenessPost(id: 'a1', title: longName, content: longAddress, category: 'Tip', audience: 'All', createdAt: now),
          ])),
    ];

/// name -> (role, bottom tab, screen)
final screens = <String, (String, int, Widget)>{
  for (final (i, n) in ['home', 'donate', 'hungerspot', 'community'].indexed)
    'donor $n': ('donor', i, const MainShell(isDonor: true)),
  for (final (i, n) in ['home', 'receive'].indexed) 'receiver $n': ('receiver', i, const MainShell(isDonor: false)),
  'login': ('donor', 0, const LoginScreen()),
  'register': ('donor', 0, const RegisterScreen()),
  'onboarding': ('donor', 0, const OnboardingScreen()),
  'new password': ('donor', 0, const NewPasswordScreen()),
  'my donations': ('donor', 0, const MyDonationsScreen()),
  'expired food': ('donor', 0, const ExpiredFoodScreen()),
  'incoming requests': ('donor', 0, const IncomingRequestsScreen()),
  'review request': ('donor', 0, const ReviewRequestScreen(requestId: 'q2')),
  'edit food': ('donor', 0, const EditFoodScreen(foodId: 'f1')),
  'detail (donor)': ('donor', 0, const DonationDetailScreen(foodId: 'f1')),
  'detail (receiver)': ('receiver', 0, const DonationDetailScreen(foodId: 'f1')),
  'waiting': ('receiver', 0, const WaitingScreen(requestId: 'q2')),
  'receiver spot': ('receiver', 0, const ReceiverSpotScreen(requestId: 'q1')),
  'tracking (donor)': ('donor', 0, const PickupTrackingScreen(requestId: 'q1')),
  'tracking (receiver)': ('receiver', 0, const PickupTrackingScreen(requestId: 'q1')),
  'chat': ('donor', 0, const RequestChatScreen(requestId: 'q1')),
  'profile': ('donor', 0, const ProfileScreen()),
  'notifications': ('donor', 0, const NotificationsScreen()),
  'feedback': ('receiver', 0, const FeedbackScreen(requestId: 'q3')),
  'feedback list': ('donor', 0, const FeedbackListScreen()),
  'awareness': ('donor', 0, const AwarenessScreen()),
  'explore': ('donor', 0, const Scaffold(body: ExploreTab())),
  'groups': ('donor', 0, const Scaffold(body: GroupsTab())),
  'events': ('donor', 0, const Scaffold(body: EventsTab())),
  'group chat': ('donor', 0, const GroupChatScreen(groupId: 'g1')),
  'group info': ('donor', 0, const GroupInfoScreen(groupId: 'g1')),
  'group new': ('donor', 0, const GroupFormScreen()),
  'event new': ('donor', 0, const CreateEventScreen()),
  'event detail': ('donor', 0, const EventDetailScreen(eventId: 'e1')),
  'event register': ('receiver', 0, const EventRegisterScreen(eventId: 'e1')),
  'event registrations': ('donor', 0, const EventRegistrationsScreen(eventId: 'e1')),
  'my events': ('donor', 0, const MyEventsScreen()),
  'admin home': ('admin', 0, const AdminHome()),
  'admin awareness': ('admin', 0, const AwarenessManageScreen()),
  'admin red flags': ('admin', 0, const RedFlagsScreen()),
  'admin analytics': ('admin', 0, const ReportsAnalyticsScreen()),
  'admin users': ('admin', 0, const UserManagementScreen()),
};

/// The default test font draws every glyph as a square; real Roboto gives
/// realistic English widths. Urdu keeps the (wider, so stricter) test font.
Future<void> loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final loader = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold']) {
    final f = File('$root/bin/cache/artifacts/material_fonts/Roboto-$w.ttf');
    if (f.existsSync()) loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadRoboto();
  });

  for (final MapEntry(key: name, value: (role, tab, screen)) in screens.entries) {
    testWidgets(name, (tester) async {
      final problems = <String>{};
      var where = '';
      final previous = FlutterError.onError;
      FlutterError.onError = (d) => problems.add('$where: ${d.exceptionAsString().split('\n').first}');
      tester.view.devicePixelRatio = 1;
      try {
        for (final lang in ['en', 'ur']) {
          currentLang = lang;
          for (final size in sizes) {
            where = '$lang ${size.width.toInt()}x${size.height.toInt()}';
            tester.view.physicalSize = size;
            final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, s) => screen)]);
            await tester.pumpWidget(ProviderScope(
              key: UniqueKey(),
              overrides: overrides(role, tab),
              child: MaterialApp.router(
                theme: AppTheme.light,
                locale: Locale(lang),
                supportedLocales: const [Locale('en'), Locale('ur')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
                routerConfig: router,
              ),
            ));
            for (var i = 0; i < 3; i++) {
              await tester.pump(const Duration(milliseconds: 300));
            }
            await tester.pumpWidget(const SizedBox());
            await tester.pump(const Duration(seconds: 1));
          }
        }
      } finally {
        FlutterError.onError = previous;
        currentLang = 'en';
        tester.view.reset();
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}

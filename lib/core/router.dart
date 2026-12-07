import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/admin/admin_home.dart';
import '../features/admin/awareness_manage_screen.dart';
import '../features/admin/red_flags_screen.dart';
import '../features/admin/reports_analytics_screen.dart';
import '../features/admin/user_management_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/awareness/awareness_screen.dart';
import '../features/community/create_event_screen.dart';
import '../features/community/event_detail_screen.dart';
import '../features/community/event_register_screen.dart';
import '../features/community/event_registrations_screen.dart';
import '../features/community/group_chat_screen.dart';
import '../features/community/group_info_screen.dart';
import '../features/community/my_events_screen.dart';
import '../features/donor/expired_food_screen.dart';
import '../features/donor/incoming_requests_screen.dart';
import '../features/donor/my_donations_screen.dart';
import '../features/donor/tracking_receiver_screen.dart';
import '../features/receiver/donation_details_screen.dart';
import '../features/receiver/live_tracking_screen.dart';
import '../features/receiver/receiver_spot_screen.dart';
import '../features/receiver/waiting_screen.dart';
import '../features/shared/feedback_screen.dart';
import '../features/shared/notifications_screen.dart';
import '../features/shell/role_gate.dart';

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<AuthState> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<AuthState> _sub;
  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = Supabase.instance.client.auth;
  final refresh = _AuthRefresh(auth.onAuthStateChange);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/onboarding',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loggedIn = auth.currentSession != null;
      final loc = state.matchedLocation;
      final authPage = loc == '/onboarding' || loc == '/login' || loc == '/register';
      if (!loggedIn && !authPage) return '/login';
      if (loggedIn && authPage) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/home', builder: (_, __) => const RoleGate()),

      // donor
      GoRoute(path: '/my-donations', builder: (_, __) => const MyDonationsScreen()),
      GoRoute(path: '/expired-food', builder: (_, __) => const ExpiredFoodScreen()),
      GoRoute(path: '/incoming-requests', builder: (_, __) => const IncomingRequestsScreen()),
      GoRoute(path: '/tracking/:id', builder: (_, s) => TrackingReceiverScreen(requestId: s.pathParameters['id']!)),

      // receiver
      GoRoute(path: '/donation/:id', builder: (_, s) => DonationDetailsScreen(foodId: s.pathParameters['id']!)),
      GoRoute(path: '/waiting/:id', builder: (_, s) => WaitingScreen(requestId: s.pathParameters['id']!)),
      GoRoute(path: '/receiver-spot/:id', builder: (_, s) => ReceiverSpotScreen(requestId: s.pathParameters['id']!)),
      GoRoute(path: '/live-tracking/:id', builder: (_, s) => LiveTrackingScreen(requestId: s.pathParameters['id']!)),

      // shared
      GoRoute(path: '/feedback/:id', builder: (_, s) => FeedbackScreen(requestId: s.pathParameters['id']!)),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/awareness', builder: (_, __) => const AwarenessScreen()),

      // community
      GoRoute(path: '/group/:id', builder: (_, s) => GroupChatScreen(groupId: s.pathParameters['id']!)),
      GoRoute(path: '/group-info/:id', builder: (_, s) => GroupInfoScreen(groupId: s.pathParameters['id']!)),
      GoRoute(path: '/event/:id', builder: (_, s) => EventDetailScreen(eventId: s.pathParameters['id']!)),
      GoRoute(path: '/event-register/:id', builder: (_, s) => EventRegisterScreen(eventId: s.pathParameters['id']!)),
      GoRoute(path: '/event-registrations/:id', builder: (_, s) => EventRegistrationsScreen(eventId: s.pathParameters['id']!)),
      GoRoute(path: '/create-event', builder: (_, __) => const CreateEventScreen()),
      GoRoute(path: '/my-events', builder: (_, __) => const MyEventsScreen()),

      // admin
      GoRoute(path: '/admin/users', builder: (_, __) => const UserManagementScreen()),
      GoRoute(path: '/admin/reports', builder: (_, __) => const ReportsAnalyticsScreen()),
      GoRoute(path: '/admin/red-flags', builder: (_, __) => const RedFlagsScreen()),
      GoRoute(path: '/admin/awareness', builder: (_, __) => const AwarenessManageScreen()),
    ],
  );
});

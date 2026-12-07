import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/admin/awareness_manage_screen.dart';
import '../features/admin/red_flags_screen.dart';
import '../features/admin/reports_analytics_screen.dart';
import '../features/admin/user_management_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/new_password_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/awareness/awareness_screen.dart';
import '../features/chat/call_screen.dart';
import '../features/chat/request_chat_screen.dart';
import '../features/community/create_event_screen.dart';
import '../features/community/event_detail_screen.dart';
import '../features/community/event_register_screen.dart';
import '../features/community/event_registrations_screen.dart';
import '../features/community/group_chat_screen.dart';
import '../features/community/group_form_screen.dart';
import '../features/community/group_info_screen.dart';
import '../features/community/my_events_screen.dart';
import '../features/donor/edit_food_screen.dart';
import '../features/donor/expired_food_screen.dart';
import '../features/donor/incoming_requests_screen.dart';
import '../features/donor/my_donations_screen.dart';
import '../features/donor/review_request_screen.dart';
import '../features/receiver/receiver_spot_screen.dart';
import '../features/receiver/waiting_screen.dart';
import '../features/shared/donation_detail_screen.dart';
import '../features/shared/feedback_list_screen.dart';
import '../features/shared/feedback_screen.dart';
import '../features/shared/notifications_screen.dart';
import '../features/shared/pickup_tracking_screen.dart';
import '../features/shared/profile_screen.dart';
import '../features/shell/role_gate.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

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

  GoRoute page(String path, Widget Function(GoRouterState s) build) => GoRoute(path: path, builder: (_, s) => build(s));
  GoRoute byId(String path, Widget Function(String id) build) => page(path, (s) => build(s.pathParameters['id']!));

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/onboarding',
    refreshListenable: Listenable.merge([refresh, passwordRecovery]),
    redirect: (context, state) {
      final loggedIn = auth.currentSession != null;
      final loc = state.matchedLocation;
      final authPage = loc == '/onboarding' || loc == '/login' || loc == '/register';
      if (!loggedIn) return authPage ? null : '/login';
      if (passwordRecovery.value) return loc == '/new-password' ? null : '/new-password';
      return authPage ? '/home' : null;
    },
    errorBuilder: (_, __) => const RoleGate(),
    routes: [
      page('/onboarding', (_) => const OnboardingScreen()),
      page('/login', (_) => const LoginScreen()),
      page('/register', (_) => const RegisterScreen()),
      page('/new-password', (_) => const NewPasswordScreen()),
      page('/home', (_) => const RoleGate()),
      page('/profile', (_) => const ProfileScreen()),
      page('/feedback-list', (_) => const FeedbackListScreen()),

      // food and pickups
      page('/my-donations', (_) => const MyDonationsScreen()),
      page('/expired-food', (_) => const ExpiredFoodScreen()),
      page('/incoming-requests', (_) => const IncomingRequestsScreen()),
      byId('/donation/:id', (id) => DonationDetailScreen(foodId: id)),
      byId('/donation/:id/edit', (id) => EditFoodScreen(foodId: id)),
      byId('/review/:id', (id) => ReviewRequestScreen(requestId: id)),
      byId('/waiting/:id', (id) => WaitingScreen(requestId: id)),
      byId('/receiver-spot/:id', (id) => ReceiverSpotScreen(requestId: id)),
      byId('/tracking/:id', (id) => PickupTrackingScreen(requestId: id)),
      byId('/live-tracking/:id', (id) => PickupTrackingScreen(requestId: id)),
      byId('/feedback/:id', (id) => FeedbackScreen(requestId: id)),
      page('/chat/:id', (s) => RequestChatScreen(requestId: s.pathParameters['id']!, offerCall: s.uri.queryParameters['call'] == '1')),
      page('/call/:id', (s) {
        final q = s.uri.queryParameters;
        final mode = q['answer'] == '1' ? CallMode.answer : (q['decline'] == '1' ? CallMode.decline : CallMode.outgoing);
        return CallScreen(requestId: s.pathParameters['id']!, mode: mode);
      }),

      page('/notifications', (_) => const NotificationsScreen()),
      page('/awareness', (_) => const AwarenessScreen()),

      // community
      byId('/group/:id', (id) => GroupChatScreen(groupId: id)),
      byId('/group-info/:id', (id) => GroupInfoScreen(groupId: id)),
      page('/group-new', (_) => const GroupFormScreen()),
      byId('/group-edit/:id', (id) => GroupFormScreen(groupId: id)),
      byId('/event/:id', (id) => EventDetailScreen(eventId: id)),
      byId('/event-register/:id', (id) => EventRegisterScreen(eventId: id)),
      byId('/event-registrations/:id', (id) => EventRegistrationsScreen(eventId: id)),
      page('/create-event', (_) => const CreateEventScreen()),
      byId('/event-edit/:id', (id) => CreateEventScreen(eventId: id)),
      page('/my-events', (_) => const MyEventsScreen()),

      // admin
      page('/admin/users', (_) => const UserManagementScreen()),
      page('/admin/reports', (_) => const ReportsAnalyticsScreen()),
      page('/admin/red-flags', (_) => const RedFlagsScreen()),
      page('/admin/awareness', (_) => const AwarenessManageScreen()),
    ],
  );
});

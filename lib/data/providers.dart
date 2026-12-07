import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'location_service.dart';
import 'models.dart';
import 'repo.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);
final repoProvider = Provider<Repo>((ref) => Repo(ref.watch(supabaseProvider)));

/// Emits on sign in / sign out. Other providers watch this so they reset.
final authStateProvider = StreamProvider<AuthState>((ref) => ref.watch(supabaseProvider).auth.onAuthStateChange);

/// Bottom navigation tab index (shared so "Request food" can jump to Receive).
final shellTabProvider = StateProvider<int>((ref) => 0);

final profileProvider = FutureProvider<Profile?>((ref) async {
  ref.watch(authStateProvider);
  final repo = ref.watch(repoProvider);
  if (repo.uid.isEmpty) return null;
  return repo.fetchMyProfile();
});

/// Where distances are measured from: saved Hungerspot, otherwise current GPS.
final originProvider = FutureProvider.autoDispose<({double lat, double lng})?>((ref) async {
  final me = await ref.watch(profileProvider.future);
  if (me != null && me.hasSpot) return (lat: me.lat!, lng: me.lng!);
  try {
    final p = await currentPosition();
    return (lat: p.latitude, lng: p.longitude);
  } catch (_) {
    return null;
  }
});

// ----- food -----
final allFoodsProvider = StreamProvider.autoDispose<List<FoodPost>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).allFoods();
});

final myFoodsProvider = StreamProvider.autoDispose<List<FoodPost>>((ref) {
  ref.watch(authStateProvider);
  final r = ref.watch(repoProvider);
  return r.myFoods(r.uid);
});

final foodProvider = StreamProvider.autoDispose.family<FoodPost?, String>((ref, id) => ref.watch(repoProvider).food(id));

// ----- requests -----
final donorRequestsProvider = StreamProvider.autoDispose<List<PickupRequest>>((ref) {
  ref.watch(authStateProvider);
  final r = ref.watch(repoProvider);
  return r.donorRequests(r.uid);
});

final receiverRequestsProvider = StreamProvider.autoDispose<List<PickupRequest>>((ref) {
  ref.watch(authStateProvider);
  final r = ref.watch(repoProvider);
  return r.receiverRequests(r.uid);
});

final requestProvider =
    StreamProvider.autoDispose.family<PickupRequest?, String>((ref, id) => ref.watch(repoProvider).request(id));

/// Refetched when the request changes status (the phone appears after accept).
final contactProvider = FutureProvider.autoDispose.family<Contact?, String>((ref, id) {
  ref.watch(requestProvider(id).select((r) => r.valueOrNull?.status));
  return ref.watch(repoProvider).contact(id);
});

final liveLocationProvider = StreamProvider.autoDispose
    .family<({double lat, double lng, DateTime at})?, String>((ref, id) => ref.watch(repoProvider).liveLocation(id));

final requestMessagesProvider =
    StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, id) => ref.watch(repoProvider).requestMessages(id));

// ----- notifications -----
final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).notifications();
});

final unreadCountProvider = Provider.autoDispose<int>((ref) {
  return ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0;
});

// ----- community -----
final groupsProvider = StreamProvider.autoDispose<List<GroupM>>((ref) => ref.watch(repoProvider).groups());
final groupMembersProvider =
    StreamProvider.autoDispose<List<GroupMember>>((ref) => ref.watch(repoProvider).allGroupMembers());
final joinRequestsProvider = StreamProvider.autoDispose<List<JoinRequest>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).joinRequests();
});
final groupMessagesProvider =
    StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, id) => ref.watch(repoProvider).groupMessages(id));

final eventsProvider = StreamProvider.autoDispose<List<EventM>>((ref) => ref.watch(repoProvider).events());
final myEventIdsProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).myRegisteredEventIds();
});

final postsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).posts();
});

final feedbackProvider = FutureProvider.autoDispose<List<FeedbackM>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).myFeedback();
});

final awarenessProvider =
    StreamProvider.autoDispose<List<AwarenessPost>>((ref) => ref.watch(repoProvider).awareness());

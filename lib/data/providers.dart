import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  return repo.fetchProfile(repo.uid);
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

final availableFoodsProvider = Provider.autoDispose<AsyncValue<List<FoodPost>>>((ref) {
  return ref.watch(allFoodsProvider).whenData((l) => l.where((f) => f.isAvailable).toList());
});

final foodProvider = FutureProvider.autoDispose.family<FoodPost, String>((ref, id) => ref.watch(repoProvider).food(id));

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
final groupProvider = FutureProvider.autoDispose.family<GroupM, String>((ref, id) => ref.watch(repoProvider).group(id));
final messagesProvider =
    StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, id) => ref.watch(repoProvider).messages(id));

final eventsProvider = StreamProvider.autoDispose<List<EventM>>((ref) => ref.watch(repoProvider).events());
final eventProvider = FutureProvider.autoDispose.family<EventM, String>((ref, id) => ref.watch(repoProvider).event(id));
final myEventIdsProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).myRegisteredEventIds();
});

final postsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(repoProvider).posts();
});

final awarenessProvider =
    StreamProvider.autoDispose<List<AwarenessPost>>((ref) => ref.watch(repoProvider).awareness());

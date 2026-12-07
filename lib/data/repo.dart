import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import 'models.dart';

/// All Supabase calls live here so screens stay clean.
class Repo {
  Repo(this.db);
  final SupabaseClient db;

  String get uid => db.auth.currentUser?.id ?? '';

  String _iso(DateTime d) => d.toUtc().toIso8601String();

  // ===================================================================
  // Auth & profile
  // ===================================================================
  Future<void> signIn(String email, String password) async {
    await db.auth.signInWithPassword(email: email, password: password);
    final p = await fetchMyProfile();
    if (p != null && p.isBlocked) {
      await db.auth.signOut();
      throw const AuthException('Your account has been blocked by an admin.');
    }
  }

  Future<void> signUp({required String email, required String password, required Map<String, dynamic> meta}) async {
    await db.auth.signUp(email: email, password: password, data: meta);
  }

  Future<void> resetPassword(String email) => db.auth.resetPasswordForEmail(
        email,
        redirectTo: kIsWeb ? '${Uri.base.origin}${Uri.base.path}' : AppConfig.mobileResetRedirect,
      );

  Future<void> setNewPassword(String password) => db.auth.updateUser(UserAttributes(password: password));

  /// Signing in again proves the current password before it is changed.
  Future<void> changePassword(String current, String next) async {
    try {
      await db.auth.signInWithPassword(email: db.auth.currentUser?.email ?? '', password: current);
    } on AuthException {
      throw const AuthException('Current password is wrong');
    }
    await setNewPassword(next);
  }

  Future<void> signOut() => db.auth.signOut();

  Future<Profile?> fetchMyProfile() async {
    final r = List<Map<String, dynamic>>.from(await db.rpc('my_profile'));
    return r.isEmpty ? null : Profile.fromMap(r.first);
  }

  Future<void> updateProfile({required String fullName, required String phone, String? avatarUrl}) async {
    await db.from('user_profiles').update({
      'full_name': fullName,
      'phone': phone,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
    }).eq('id', uid);
  }

  Future<void> updateSpot(double lat, double lng, String address) async {
    await db.from('user_profiles').update({'lat': lat, 'lng': lng, 'spot_address': address}).eq('id', uid);
    await db.from('hunger_spots').insert({'user_id': uid, 'lat': lat, 'lng': lng, 'address': address});
  }

  Future<String> uploadImage(Uint8List bytes, {String folder = 'misc'}) async {
    final path = '$folder/${uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await db.storage.from('images').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
    return db.storage.from('images').getPublicUrl(path);
  }

  // ===================================================================
  // Food
  // ===================================================================
  Stream<List<FoodPost>> allFoods() => db
      .from('food_posts')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(FoodPost.fromMap).toList());

  Stream<List<FoodPost>> myFoods(String donorId) => db
      .from('food_posts')
      .stream(primaryKey: ['id'])
      .eq('donor_id', donorId)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(FoodPost.fromMap).toList());

  Stream<FoodPost?> food(String id) => db
      .from('food_posts')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .map((rows) => rows.isEmpty ? null : FoodPost.fromMap(rows.first));

  Map<String, dynamic> _foodFields(String name, String type, String category, int qty, DateTime cooked, DateTime expiry, String? imageUrl) => {
        'meal_name': name,
        'meal_type': type,
        'category': category,
        'quantity': qty,
        'cooked_time': _iso(cooked),
        'expiry_time': _iso(expiry),
        if (imageUrl != null) 'image_url': imageUrl,
      };

  Future<void> postFood({
    required Profile me,
    required String name,
    required String type,
    required String category,
    required int qty,
    required DateTime cooked,
    required DateTime expiry,
    String? imageUrl,
  }) async {
    await db.from('food_posts').insert({
      ..._foodFields(name, type, category, qty, cooked, expiry, imageUrl),
      'donor_id': me.id,
      'donor_name': me.fullName,
      'donor_lat': me.lat,
      'donor_lng': me.lng,
      'donor_address': me.locationLabel,
    });
  }

  Future<void> updateFood(
    String id, {
    required String name,
    required String type,
    required String category,
    required int qty,
    required DateTime cooked,
    required DateTime expiry,
    String? imageUrl,
  }) async {
    final rows = await db.from('food_posts').update(_foodFields(name, type, category, qty, cooked, expiry, imageUrl)).eq('id', id).select('id');
    if (rows.isEmpty) throw Exception('DONATION_CLOSED');
  }

  Future<void> deleteFood(String id) async {
    final rows = await db.from('food_posts').delete().eq('id', id).select('id');
    if (rows.isEmpty) throw Exception('DONATION_CLOSED');
  }

  Future<void> cancelDonation(String id, String? reason) => db.rpc('cancel_donation', params: {'p_food': id, 'p_reason': reason});

  // ===================================================================
  // Pickup requests (all state changes are database functions)
  // ===================================================================
  Stream<List<PickupRequest>> donorRequests(String id) => db
      .from('pickup_requests')
      .stream(primaryKey: ['id'])
      .eq('donor_id', id)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(PickupRequest.fromMap).toList());

  Stream<List<PickupRequest>> receiverRequests(String id) => db
      .from('pickup_requests')
      .stream(primaryKey: ['id'])
      .eq('receiver_id', id)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(PickupRequest.fromMap).toList());

  Stream<PickupRequest?> request(String id) => db
      .from('pickup_requests')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .map((rows) => rows.isEmpty ? null : PickupRequest.fromMap(rows.first));

  /// [lat]/[lng] (current GPS) are only used when no Hungerspot is saved.
  Future<String> requestFood(String foodId, {double? lat, double? lng}) async =>
      await db.rpc('create_request', params: {'p_food': foodId, 'p_lat': lat, 'p_lng': lng}) as String;

  Future<void> respondRequest(String id, bool accept, [String? reason]) =>
      db.rpc('respond_request', params: {'p_request': id, 'p_accept': accept, 'p_reason': reason});

  Future<void> cancelRequest(String id) => db.rpc('cancel_request', params: {'p_request': id});
  Future<void> expireRequest(String id) => db.rpc('expire_request', params: {'p_request': id});

  Future<void> setReceiverLocation(String id, double lat, double lng, String address) =>
      db.rpc('confirm_receiver_spot', params: {'p_request': id, 'p_lat': lat, 'p_lng': lng, 'p_address': address});

  Future<void> markReceived(String id) => db.rpc('mark_received', params: {'p_request': id});

  Future<Contact?> contact(String requestId) async {
    final r = List<Map<String, dynamic>>.from(await db.rpc('request_contact', params: {'p_request': requestId}));
    return r.isEmpty ? null : Contact.fromMap(r.first);
  }

  // ----- live location -----
  Future<void> pushLocation(String requestId, double lat, double lng) => db
      .from('live_locations')
      .upsert({'request_id': requestId, 'lat': lat, 'lng': lng, 'updated_at': _iso(DateTime.now())});

  Stream<({double lat, double lng, DateTime at})?> liveLocation(String requestId) => db
      .from('live_locations')
      .stream(primaryKey: ['request_id'])
      .eq('request_id', requestId)
      .map((rows) => rows.isEmpty
          ? null
          : (
              lat: (rows.first['lat'] as num).toDouble(),
              lng: (rows.first['lng'] as num).toDouble(),
              at: DateTime.parse(rows.first['updated_at'] as String).toLocal(),
            ));

  // ----- feedback -----
  Future<void> submitFeedback({
    required PickupRequest r,
    required String role,
    required String name,
    required int rating,
    required String message,
  }) async {
    await db.from('feedback').insert({
      'request_id': r.id,
      'food_id': r.foodId,
      'from_user': uid,
      'to_user': uid == r.donorId ? r.receiverId : r.donorId,
      'from_role': role,
      'name': name,
      'rating': rating,
      'message': message,
    });
  }

  Future<List<FeedbackM>> myFeedback() async {
    final r = await db.from('feedback').select().or('to_user.eq.$uid,from_user.eq.$uid').order('created_at', ascending: false);
    return r.map<FeedbackM>(FeedbackM.fromMap).toList();
  }

  // ===================================================================
  // Chat (request chat and group chat share the message model)
  // ===================================================================
  Stream<List<ChatMessage>> requestMessages(String requestId) => db
      .from('request_messages')
      .stream(primaryKey: ['id'])
      .eq('request_id', requestId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(ChatMessage.fromMap).toList());

  Future<void> sendRequestMessage(String requestId, {String kind = 'text', String? body, String? mediaPath, int? durationMs}) =>
      db.from('request_messages').insert(
          {'request_id': requestId, 'sender_id': uid, 'kind': kind, 'body': body, 'media_url': mediaPath, 'duration_ms': durationMs});

  Future<void> markMessagesRead(String requestId) => db.rpc('mark_messages_read', params: {'p_request': requestId});

  /// [folder] is "request/<id>" or "group/<id>". Returns the private storage path.
  Future<String> uploadChatMedia(String folder, Uint8List bytes, {required String ext, required String contentType}) async {
    final path = '$folder/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await db.storage.from('chat-media').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType));
    return path;
  }

  final _signed = <String, Future<String>>{};
  Future<String> signedUrl(String path) =>
      _signed[path] ??= db.storage.from('chat-media').createSignedUrl(path, 60 * 60 * 24);

  Future<void> ringCall(String requestId) => db.rpc('ring_call', params: {'p_request': requestId});

  RealtimeChannel callChannel(String requestId) =>
      db.channel('call:$requestId', opts: const RealtimeChannelConfig(private: true));

  // ===================================================================
  // Notifications
  // ===================================================================
  Stream<List<AppNotification>> notifications() => db
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(AppNotification.fromMap).toList());

  Future<void> markNotificationRead(String id) => db.from('notifications').update({'is_read': true}).eq('id', id);

  Future<void> markAllNotificationsRead() =>
      db.from('notifications').update({'is_read': true}).eq('user_id', uid).eq('is_read', false);

  // ===================================================================
  // Groups
  // ===================================================================
  Stream<List<GroupM>> groups() => db
      .from('groups')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(GroupM.fromMap).toList());

  Stream<List<GroupMember>> allGroupMembers() =>
      db.from('group_members').stream(primaryKey: ['id']).map((rows) => rows.map(GroupMember.fromMap).toList());

  /// Row security returns my own requests/invites and those of groups I manage.
  Stream<List<JoinRequest>> joinRequests() => db
      .from('group_join_requests')
      .stream(primaryKey: ['id'])
      .map((rows) => rows.map(JoinRequest.fromMap).where((q) => q.status == 'pending').toList());

  Map<String, dynamic> _groupFields(String name, String desc, bool isPublic, String audience, String? photoUrl, double? lat, double? lng, double? km) => {
        'name': name,
        'description': desc,
        'is_public': isPublic,
        'audience': audience,
        if (photoUrl != null) 'photo_url': photoUrl,
        'area_lat': km == null ? null : lat,
        'area_lng': km == null ? null : lng,
        'area_km': km,
      };

  /// Creates (id null) or edits a group. The database adds the creator as owner.
  Future<void> saveGroup({
    String? id,
    required String name,
    required String description,
    required bool isPublic,
    required String audience,
    String? photoUrl,
    double? areaLat,
    double? areaLng,
    double? areaKm,
  }) async {
    final data = _groupFields(name, description, isPublic, audience, photoUrl, areaLat, areaLng, areaKm);
    if (id == null) {
      await db.from('groups').insert({...data, 'creator_id': uid});
    } else {
      await db.from('groups').update(data).eq('id', id);
    }
  }

  Future<void> deleteGroup(String id) => db.from('groups').delete().eq('id', id);

  /// Returns 'joined' or 'requested'.
  Future<String> joinGroup(String id) async => await db.rpc('join_group', params: {'p_group': id}) as String;
  Future<void> leaveGroup(String id) => db.rpc('leave_group', params: {'p_group': id});
  Future<void> removeMember(String groupId, String userId) =>
      db.rpc('remove_member', params: {'p_group': groupId, 'p_user': userId});
  Future<void> setMemberRole(String groupId, String userId, String role) =>
      db.rpc('set_member_role', params: {'p_group': groupId, 'p_user': userId, 'p_role': role});
  Future<void> invite(String groupId, String userId) =>
      db.rpc('invite_to_group', params: {'p_group': groupId, 'p_user': userId});
  Future<void> respondJoinRequest(String id, bool approve) =>
      db.rpc('respond_group_request', params: {'p_id': id, 'p_approve': approve});

  Future<List<Profile>> searchUsers(String query) async {
    final r = List<Map<String, dynamic>>.from(await db.rpc('search_users', params: {'p_query': query}));
    return r.map(Profile.fromMap).toList();
  }

  /// Public profile fields for a set of ids.
  Future<Map<String, Profile>> publicProfiles(Iterable<String> ids) async {
    if (ids.isEmpty) return {};
    final r = await db.from('user_profiles').select('id, full_name, role, user_type, avatar_url').inFilter('id', ids.toList());
    return {for (final m in r) m['id'] as String: Profile.fromMap(m)};
  }

  Stream<List<ChatMessage>> groupMessages(String groupId) => db
      .from('group_messages')
      .stream(primaryKey: ['id'])
      .eq('group_id', groupId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(ChatMessage.fromMap).toList());

  Future<void> sendGroupMessage(String groupId, String senderName,
          {String kind = 'text', String? body, String? mediaPath, int? durationMs}) =>
      db.from('group_messages').insert({
        'group_id': groupId,
        'sender_id': uid,
        'sender_name': senderName,
        'content': body ?? '',
        'kind': kind,
        'media_url': mediaPath,
        'duration_ms': durationMs,
      });

  // ===================================================================
  // Events
  // ===================================================================
  Stream<List<EventM>> events() => db
      .from('events')
      .stream(primaryKey: ['id'])
      .order('event_date', ascending: true)
      .map((rows) => rows.map(EventM.fromMap).toList());

  Future<void> saveEvent({
    String? id,
    required String title,
    required String description,
    required DateTime date,
    required String location,
    required String organizer,
    double? lat,
    double? lng,
    int? capacity,
    String? imageUrl,
  }) async {
    final data = {
      'title': title,
      'description': description,
      'event_date': _iso(date),
      'location': location,
      'organizer_name': organizer,
      'lat': lat,
      'lng': lng,
      'capacity': capacity,
      if (imageUrl != null) 'image_url': imageUrl,
    };
    if (id == null) {
      await db.from('events').insert({...data, 'creator_id': uid});
    } else {
      await db.from('events').update(data).eq('id', id);
    }
  }

  Future<void> cancelEvent(String id) => db.from('events').update({'cancelled': true}).eq('id', id);

  /// Registrations are removed by cascade; the database notifies registered people.
  Future<void> deleteEvent(String id) => db.from('events').delete().eq('id', id);

  Stream<Set<String>> myRegisteredEventIds() => db
      .from('event_registrations')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .map((rows) => rows.map((r) => r['event_id'] as String).toSet());

  Future<void> registerForEvent(String eventId, String name, String phone, String email) =>
      db.from('event_registrations').insert({'event_id': eventId, 'user_id': uid, 'full_name': name, 'phone': phone, 'email': email});

  Future<void> leaveEvent(String eventId) => db.from('event_registrations').delete().eq('event_id', eventId).eq('user_id', uid);

  Future<List<Map<String, dynamic>>> registrations(String eventId) async =>
      List<Map<String, dynamic>>.from(await db.from('event_registrations').select().eq('event_id', eventId).order('created_at'));

  // ===================================================================
  // Community feed (Explore)
  // ===================================================================
  Future<List<Map<String, dynamic>>> posts() async => List<Map<String, dynamic>>.from(await db
      .from('community_posts')
      .select('*, post_likes(user_id), post_comments(id)')
      .order('created_at', ascending: false));

  Future<void> createPost(String authorName, String content, String? imageUrl) =>
      db.from('community_posts').insert({'author_id': uid, 'author_name': authorName, 'content': content, 'image_url': imageUrl});

  Future<void> updatePost(String id, String content) => db.from('community_posts').update({'content': content}).eq('id', id);
  Future<void> deletePost(String id) => db.from('community_posts').delete().eq('id', id);

  Future<void> toggleLike(String postId, bool currentlyLiked) async {
    if (currentlyLiked) {
      await db.from('post_likes').delete().eq('post_id', postId).eq('user_id', uid);
    } else {
      await db.from('post_likes').insert({'post_id': postId, 'user_id': uid});
    }
  }

  Future<List<Map<String, dynamic>>> comments(String postId) async =>
      List<Map<String, dynamic>>.from(await db.from('post_comments').select().eq('post_id', postId).order('created_at'));

  Future<void> addComment(String postId, String userName, String text) =>
      db.from('post_comments').insert({'post_id': postId, 'user_id': uid, 'user_name': userName, 'content': text});

  Future<void> updateComment(String id, String text) => db.from('post_comments').update({'content': text}).eq('id', id);
  Future<void> deleteComment(String id) => db.from('post_comments').delete().eq('id', id);

  Future<void> report({
    required String targetType,
    required String targetId,
    String? ownerId,
    required String title,
    required String reason,
    String note = '',
  }) =>
      db.from('reports').insert({
        'reporter_id': uid,
        'target_type': targetType,
        'target_id': targetId,
        'owner_id': ownerId,
        'target_title': title.length > 60 ? '${title.substring(0, 60)}…' : title,
        'reason': reason,
        'note': note.isEmpty ? null : note,
      });

  // ===================================================================
  // Awareness
  // ===================================================================
  Stream<List<AwarenessPost>> awareness() => db
      .from('awareness_posts')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(AwarenessPost.fromMap).toList());

  Future<void> saveAwareness({
    String? id,
    required String title,
    required String content,
    required String category,
    required String audience,
    String? imageUrl,
  }) async {
    final data = {
      'title': title,
      'content': content,
      'category': category,
      'audience': audience,
      if (imageUrl != null) 'image_url': imageUrl,
    };
    if (id == null) {
      await db.from('awareness_posts').insert(data);
    } else {
      await db.from('awareness_posts').update(data).eq('id', id);
    }
  }

  Future<void> deleteAwareness(String id) => db.from('awareness_posts').delete().eq('id', id);

  // ===================================================================
  // Admin
  // ===================================================================
  Future<List<Profile>> allProfiles() async =>
      List<Map<String, dynamic>>.from(await db.rpc('admin_profiles')).map(Profile.fromMap).toList();

  Future<void> setBlocked(String id, bool blocked) => db.from('user_profiles').update({'is_blocked': blocked}).eq('id', id);

  Future<void> setVerified(String id, bool verified) => db.from('user_profiles').update({'is_verified': verified}).eq('id', id);

  /// {total, done, pending} for one donor
  Future<Map<String, int>> donorStats(String donorId) async {
    final rows = await db.from('food_posts').select('status, expiry_time').eq('donor_id', donorId);
    int done = 0, pending = 0;
    for (final r in rows) {
      final s = r['status'] as String;
      if (s == 'received') {
        done++;
      } else if (s == 'pending' && DateTime.parse(r['expiry_time'] as String).isAfter(DateTime.now())) {
        pending++;
      }
    }
    return {'total': rows.length, 'done': done, 'pending': pending};
  }

  /// {total, done, pending} for one receiver (requests)
  Future<Map<String, int>> receiverStats(String receiverId) async {
    final rows = await db.from('pickup_requests').select('status').eq('receiver_id', receiverId);
    int done = 0, pending = 0;
    for (final r in rows) {
      final s = r['status'] as String;
      if (s == 'completed') done++;
      if (s == 'pending' || s == 'accepted') pending++;
    }
    return {'total': rows.length, 'done': done, 'pending': pending};
  }

  Future<List<ReportM>> reports(String status) async {
    final r = await db.from('reports').select().eq('status', status).order('created_at', ascending: false);
    return r.map<ReportM>((m) => ReportM.fromMap(m)).toList();
  }

  Future<void> dismissReport(String id) => db.from('reports').update({'status': 'dismissed'}).eq('id', id);

  /// Admin removes the reported content (a reported user is blocked) and the owner is told.
  Future<void> removeReported(ReportM r) async {
    const tables = {'post': 'community_posts', 'group': 'groups', 'event': 'events', 'comment': 'post_comments'};
    final table = tables[r.targetType];
    if (table != null) await db.from(table).delete().eq('id', r.targetId);
    if (r.targetType == 'user') await setBlocked(r.targetId, true);
    await db.from('reports').update({'status': 'removed'}).eq('id', r.id);
    if (r.ownerId != null) {
      await db.from('notifications').insert({
        'user_id': r.ownerId,
        'title': 'Your ${r.targetType} was removed: ${r.reason}',
        'body': '"${r.targetTitle}" was removed by an admin.',
        'type': 'removal',
      });
    }
  }

  Future<List<AppNotification>> removalLog() async {
    final r = await db.from('notifications').select().eq('type', 'removal').order('created_at', ascending: false);
    return r.map<AppNotification>((m) => AppNotification.fromMap(m)).toList();
  }
}

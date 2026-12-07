import 'dart:typed_data';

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
    final p = await fetchProfile(uid);
    if (p != null && p.isBlocked) {
      await db.auth.signOut();
      throw AuthException('Your account has been blocked by an admin.');
    }
  }

  Future<void> signUp({required String email, required String password, required Map<String, dynamic> meta}) async {
    await db.auth.signUp(email: email, password: password, data: meta);
  }

  Future<void> resetPassword(String email) => db.auth.resetPasswordForEmail(email);
  Future<void> signOut() => db.auth.signOut();

  Future<Profile?> fetchProfile(String id) async {
    final r = await db.from('user_profiles').select().eq('id', id).maybeSingle();
    return r == null ? null : Profile.fromMap(r);
  }

  Future<void> updateSpot(double lat, double lng, String address) async {
    await db.from('user_profiles').update({'lat': lat, 'lng': lng, 'spot_address': address}).eq('id', uid);
    await db.from('hunger_spots').insert({'user_id': uid, 'lat': lat, 'lng': lng, 'address': address});
  }

  Future<String> uploadImage(Uint8List bytes, {String folder = 'misc', String ext = 'jpg'}) async {
    final path = '$folder/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await db.storage.from('images').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: 'image/$ext'));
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

  Future<FoodPost> food(String id) async =>
      FoodPost.fromMap(await db.from('food_posts').select().eq('id', id).single());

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
      'donor_id': me.id,
      'donor_name': me.fullName,
      'meal_name': name,
      'meal_type': type,
      'category': category,
      'quantity': qty,
      'cooked_time': _iso(cooked),
      'expiry_time': _iso(expiry),
      'image_url': imageUrl,
      'donor_lat': me.lat,
      'donor_lng': me.lng,
      'donor_address': me.locationLabel,
    });
  }

  // ===================================================================
  // Pickup requests (the donor <-> receiver flow)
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

  /// Receiver asks for a food post. Returns the new request id.
  Future<String> requestFood(FoodPost f, Profile me) async {
    // claim the food first so two receivers cannot request the same one
    final claimed = await db
        .from('food_posts')
        .update({'status': 'in_progress', 'receiver_id': me.id, 'receiver_name': me.fullName})
        .eq('id', f.id)
        .eq('status', 'pending')
        .select();
    if (claimed.isEmpty) throw Exception('Someone else has already requested this food.');

    final row = await db
        .from('pickup_requests')
        .insert({
          'food_id': f.id,
          'donor_id': f.donorId,
          'receiver_id': me.id,
          'meal_name': f.mealName,
          'receiver_name': me.fullName,
          'receiver_address': me.locationLabel,
          'pickup_method': 'self',
          'expires_at': _iso(DateTime.now().add(const Duration(seconds: AppConfig.requestTimeoutSeconds))),
        })
        .select()
        .single();
    await notify(f.donorId, 'New food request', '${me.fullName} requested ${f.mealName}', 'request');
    return row['id'] as String;
  }

  Future<void> acceptRequest(PickupRequest r) async {
    final upd = await db
        .from('pickup_requests')
        .update({'status': 'accepted'})
        .eq('id', r.id)
        .eq('status', 'pending')
        .select();
    if (upd.isEmpty) throw Exception('This request is no longer available.');
    await db.from('food_posts').update({'status': 'accepted'}).eq('id', r.foodId);
    await notify(r.receiverId, 'Request accepted', 'Your request for ${r.mealName} has been accepted!', 'accepted');
  }

  /// status: rejected | expired | cancelled. Food goes back to the public list.
  Future<void> closeRequest(PickupRequest r, String status) async {
    final upd = await db
        .from('pickup_requests')
        .update({'status': status})
        .eq('id', r.id)
        .inFilter('status', ['pending', 'accepted'])
        .select();
    if (upd.isEmpty) return;
    await db
        .from('food_posts')
        .update({'status': 'pending', 'receiver_id': null, 'receiver_name': null})
        .eq('id', r.foodId);
    if (status == 'rejected') {
      await notify(r.receiverId, 'Request declined', 'Your request for ${r.mealName} was declined.', 'info');
    }
  }

  Future<void> setReceiverLocation(String requestId, double lat, double lng, String address) async {
    await db.from('pickup_requests').update({
      'receiver_lat': lat,
      'receiver_lng': lng,
      'receiver_address': address,
      'receiver_confirmed': true,
    }).eq('id', requestId);
  }

  Future<void> markReceived(PickupRequest r) async {
    await db
        .from('pickup_requests')
        .update({'status': 'completed', 'received_at': _iso(DateTime.now())}).eq('id', r.id);
    await db.from('food_posts').update({'status': 'received'}).eq('id', r.foodId);
    await notify(r.donorId, 'Food received', '${r.receiverName} received ${r.mealName}. Thank you!', 'received');
  }

  Future<void> submitFeedback({
    required String requestId,
    required String foodId,
    required String toUser,
    required String role,
    required String name,
    required int rating,
    required String message,
  }) async {
    await db.from('feedback').insert({
      'request_id': requestId,
      'food_id': foodId,
      'from_user': uid,
      'to_user': toUser,
      'from_role': role,
      'name': name,
      'rating': rating,
      'message': message,
    });
  }

  // ===================================================================
  // Notifications
  // ===================================================================
  Stream<List<AppNotification>> notifications() => db
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(AppNotification.fromMap).toList());

  Future<void> notify(String userId, String title, String body, String type) async {
    await db.from('notifications').insert({'user_id': userId, 'title': title, 'body': body, 'type': type});
  }

  Future<void> markNotificationRead(String id) async {
    await db.from('notifications').update({'is_read': true}).eq('id', id);
  }

  Future<void> markAllNotificationsRead() async {
    await db.from('notifications').update({'is_read': true}).eq('user_id', uid).eq('is_read', false);
  }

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

  Future<GroupM> group(String id) async => GroupM.fromMap(await db.from('groups').select().eq('id', id).single());

  Future<void> createGroup(String name, String desc, bool isPublic) async {
    final g = await db
        .from('groups')
        .insert({'name': name, 'description': desc, 'is_public': isPublic, 'creator_id': uid})
        .select()
        .single();
    await db.from('group_members').insert({'group_id': g['id'], 'user_id': uid, 'role': 'admin'});
  }

  Future<void> updateGroupDescription(String id, String desc) async {
    await db.from('groups').update({'description': desc}).eq('id', id);
  }

  Future<void> joinGroup(String groupId) async {
    await db.from('group_members').insert({'group_id': groupId, 'user_id': uid, 'role': 'member'});
  }

  Future<void> leaveGroup(String groupId) async {
    await db.from('group_members').delete().eq('group_id', groupId).eq('user_id', uid);
  }

  Future<List<Map<String, dynamic>>> groupMembersDetail(String groupId) async {
    final r = await db
        .from('group_members')
        .select('role, user:user_profiles!user_id(full_name, address, avatar_url)')
        .eq('group_id', groupId);
    return List<Map<String, dynamic>>.from(r);
  }

  Stream<List<ChatMessage>> messages(String groupId) => db
      .from('group_messages')
      .stream(primaryKey: ['id'])
      .eq('group_id', groupId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(ChatMessage.fromMap).toList());

  Future<void> sendMessage(String groupId, String senderName, String text) async {
    await db
        .from('group_messages')
        .insert({'group_id': groupId, 'sender_id': uid, 'sender_name': senderName, 'content': text});
  }

  // ===================================================================
  // Events
  // ===================================================================
  Stream<List<EventM>> events() => db
      .from('events')
      .stream(primaryKey: ['id'])
      .order('event_date', ascending: true)
      .map((rows) => rows.map(EventM.fromMap).toList());

  Future<EventM> event(String id) async => EventM.fromMap(await db.from('events').select().eq('id', id).single());

  Future<void> createEvent({
    required String title,
    required String description,
    required DateTime date,
    required String location,
    required String organizer,
    String? imageUrl,
  }) async {
    await db.from('events').insert({
      'title': title,
      'description': description,
      'event_date': _iso(date),
      'location': location,
      'organizer_name': organizer,
      'image_url': imageUrl,
      'creator_id': uid,
    });
  }

  Future<void> deleteEvent(String id) async {
    await db.from('events').delete().eq('id', id);
  }

  Stream<Set<String>> myRegisteredEventIds() => db
      .from('event_registrations')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .map((rows) => rows.map((r) => r['event_id'] as String).toSet());

  Future<void> registerForEvent(String eventId, String name, String phone, String email) async {
    await db
        .from('event_registrations')
        .insert({'event_id': eventId, 'user_id': uid, 'full_name': name, 'phone': phone, 'email': email});
  }

  Future<void> leaveEvent(String eventId) async {
    await db.from('event_registrations').delete().eq('event_id', eventId).eq('user_id', uid);
  }

  Future<List<Map<String, dynamic>>> registrations(String eventId) async {
    final r = await db.from('event_registrations').select().eq('event_id', eventId).order('created_at');
    return List<Map<String, dynamic>>.from(r);
  }

  // ===================================================================
  // Community feed (Explore)
  // ===================================================================
  Future<List<Map<String, dynamic>>> posts() async {
    final r = await db
        .from('community_posts')
        .select('*, post_likes(user_id), post_comments(id)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(r);
  }

  Future<void> createPost(String authorName, String content, String? imageUrl) async {
    await db
        .from('community_posts')
        .insert({'author_id': uid, 'author_name': authorName, 'content': content, 'image_url': imageUrl});
  }

  Future<void> toggleLike(String postId, bool currentlyLiked) async {
    if (currentlyLiked) {
      await db.from('post_likes').delete().eq('post_id', postId).eq('user_id', uid);
    } else {
      await db.from('post_likes').insert({'post_id': postId, 'user_id': uid});
    }
  }

  Future<List<Map<String, dynamic>>> comments(String postId) async {
    final r = await db.from('post_comments').select().eq('post_id', postId).order('created_at');
    return List<Map<String, dynamic>>.from(r);
  }

  Future<void> addComment(String postId, String userName, String text) async {
    await db
        .from('post_comments')
        .insert({'post_id': postId, 'user_id': uid, 'user_name': userName, 'content': text});
  }

  Future<void> report({
    required String targetType,
    required String targetId,
    String? ownerId,
    required String title,
    required String reason,
  }) async {
    await db.from('reports').insert({
      'reporter_id': uid,
      'target_type': targetType,
      'target_id': targetId,
      'owner_id': ownerId,
      'target_title': title,
      'reason': reason,
    });
  }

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

  Future<void> deleteAwareness(String id) async {
    await db.from('awareness_posts').delete().eq('id', id);
  }

  // ===================================================================
  // Admin
  // ===================================================================
  Future<List<Profile>> allProfiles() async {
    final r = await db.from('user_profiles').select().neq('role', 'admin').order('created_at', ascending: false);
    return r.map<Profile>((m) => Profile.fromMap(m)).toList();
  }

  Future<void> setBlocked(String id, bool blocked) async {
    await db.from('user_profiles').update({'is_blocked': blocked}).eq('id', id);
  }

  Future<void> setVerified(String id, bool verified) async {
    await db.from('user_profiles').update({'is_verified': verified}).eq('id', id);
  }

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

  Future<void> dismissReport(String id) async {
    await db.from('reports').update({'status': 'dismissed'}).eq('id', id);
  }

  /// Admin removes the reported content and the owner gets a notification.
  Future<void> removeReported(ReportM r) async {
    const tables = {'post': 'community_posts', 'group': 'groups', 'event': 'events'};
    final table = tables[r.targetType];
    if (table != null) await db.from(table).delete().eq('id', r.targetId);
    await db.from('reports').update({'status': 'removed'}).eq('id', r.id);
    if (r.ownerId != null) {
      await notify(r.ownerId!, 'Your ${r.targetType} was removed: ${r.reason}',
          '"${r.targetTitle}" was removed by an admin.', 'removal');
    }
  }

  Future<List<AppNotification>> removalLog() async {
    final r = await db.from('notifications').select().eq('type', 'removal').order('created_at', ascending: false);
    return r.map<AppNotification>((m) => AppNotification.fromMap(m)).toList();
  }
}

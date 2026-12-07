import '../core/geo.dart';

DateTime _t(dynamic v) => v == null ? DateTime.now() : DateTime.parse(v as String).toLocal();
double? _d(dynamic v) => v == null ? null : (v as num).toDouble();

class Profile {
  const Profile({
    required this.id,
    required this.fullName,
    this.email = '',
    this.phone = '',
    this.address = '',
    required this.role,
    this.userType = '',
    this.spotAddress = '',
    this.avatarUrl,
    this.isBlocked = false,
    this.isVerified = false,
    this.lat,
    this.lng,
  });
  final String id, fullName, email, phone, address, role, userType, spotAddress;
  final String? avatarUrl;
  final bool isBlocked, isVerified;
  final double? lat, lng;

  bool get isDonor => role == 'donor';
  bool get isReceiver => role == 'receiver';
  bool get isAdmin => role == 'admin';
  bool get hasSpot => isRealPoint(lat, lng);
  String get locationLabel => spotAddress.isNotEmpty ? spotAddress : address;

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        fullName: m['full_name'] ?? '',
        email: m['email'] ?? '',
        phone: m['phone'] ?? '',
        address: m['address'] ?? '',
        role: m['role'] ?? 'receiver',
        userType: m['user_type'] ?? '',
        spotAddress: m['spot_address'] ?? '',
        avatarUrl: m['avatar_url'] as String?,
        isBlocked: m['is_blocked'] ?? false,
        isVerified: m['is_verified'] ?? false,
        lat: _d(m['lat']),
        lng: _d(m['lng']),
      );
}

class FoodPost {
  const FoodPost({
    required this.id,
    required this.donorId,
    required this.donorName,
    required this.mealName,
    required this.mealType,
    required this.category,
    required this.quantity,
    required this.cookedTime,
    required this.expiryTime,
    required this.status,
    required this.createdAt,
    this.imageUrl,
    this.receiverId,
    this.receiverName,
    this.donorLat,
    this.donorLng,
    this.donorAddress,
  });
  final String id, donorId, donorName, mealName, mealType, category, status;
  final int quantity;
  final DateTime cookedTime, expiryTime, createdAt;
  final String? imageUrl, receiverId, receiverName, donorAddress;
  final double? donorLat, donorLng;

  /// pending / in_progress / accepted / received / expired / cancelled
  String get effectiveStatus => (status == 'pending' && expiryTime.isBefore(DateTime.now())) ? 'expired' : status;
  bool get isAvailable => effectiveStatus == 'pending';
  bool get isExpired => effectiveStatus == 'expired';
  bool get hasLocation => isRealPoint(donorLat, donorLng);

  double? distanceFrom(double? lat, double? lng) =>
      (hasLocation && lat != null && lng != null) ? distanceKm(lat, lng, donorLat!, donorLng!) : null;

  factory FoodPost.fromMap(Map<String, dynamic> m) => FoodPost(
        id: m['id'] as String,
        donorId: m['donor_id'] as String,
        donorName: m['donor_name'] ?? '',
        mealName: m['meal_name'] ?? '',
        mealType: m['meal_type'] ?? '',
        category: m['category'] ?? 'Veg',
        quantity: (m['quantity'] as num?)?.toInt() ?? 1,
        cookedTime: _t(m['cooked_time']),
        expiryTime: _t(m['expiry_time']),
        status: m['status'] ?? 'pending',
        createdAt: _t(m['created_at']),
        imageUrl: m['image_url'] as String?,
        receiverId: m['receiver_id'] as String?,
        receiverName: m['receiver_name'] as String?,
        donorLat: _d(m['donor_lat']),
        donorLng: _d(m['donor_lng']),
        donorAddress: m['donor_address'] as String?,
      );
}

class PickupRequest {
  const PickupRequest({
    required this.id,
    required this.foodId,
    required this.donorId,
    required this.receiverId,
    required this.status,
    required this.mealName,
    required this.receiverName,
    required this.receiverAddress,
    required this.pickupMethod,
    required this.createdAt,
    required this.expiresAt,
    required this.receiverConfirmed,
    this.receiverLat,
    this.receiverLng,
    this.distance,
    this.declineReason,
    this.cancelReason,
  });
  final String id, foodId, donorId, receiverId, status, mealName, receiverName, receiverAddress, pickupMethod;
  final DateTime createdAt, expiresAt;
  final bool receiverConfirmed;
  final double? receiverLat, receiverLng, distance;
  final String? declineReason, cancelReason;

  bool get isPending => status == 'pending';
  bool get isLivePending => isPending && expiresAt.isAfter(DateTime.now());
  bool get isAccepted => status == 'accepted';
  bool get isActive => isAccepted || isLivePending;
  bool get isClosed => const ['rejected', 'expired', 'cancelled'].contains(status);
  bool get hasReceiverLocation => receiverLat != null && receiverLng != null;

  factory PickupRequest.fromMap(Map<String, dynamic> m) => PickupRequest(
        id: m['id'] as String,
        foodId: m['food_id'] as String,
        donorId: m['donor_id'] as String,
        receiverId: m['receiver_id'] as String,
        status: m['status'] ?? 'pending',
        mealName: m['meal_name'] ?? '',
        receiverName: m['receiver_name'] ?? '',
        receiverAddress: m['receiver_address'] ?? '',
        pickupMethod: m['pickup_method'] ?? 'self',
        createdAt: _t(m['created_at']),
        expiresAt: _t(m['expires_at']),
        receiverConfirmed: m['receiver_confirmed'] ?? false,
        receiverLat: _d(m['receiver_lat']),
        receiverLng: _d(m['receiver_lng']),
        distance: _d(m['distance_km']),
        declineReason: m['decline_reason'] as String?,
        cancelReason: m['cancel_reason'] as String?,
      );
}

/// The other person of a request. [phone] is null until the request is accepted.
class Contact {
  const Contact({required this.userId, required this.name, this.phone, this.avatarUrl, this.rating, this.ratingCount = 0});
  final String userId, name;
  final String? phone, avatarUrl;
  final double? rating;
  final int ratingCount;
  factory Contact.fromMap(Map<String, dynamic> m) => Contact(
        userId: m['user_id'] as String,
        name: m['full_name'] ?? '',
        phone: m['phone'] as String?,
        avatarUrl: m['avatar_url'] as String?,
        rating: _d(m['rating']),
        ratingCount: (m['rating_count'] as num?)?.toInt() ?? 0,
      );
}

class FeedbackM {
  const FeedbackM({required this.id, required this.name, required this.rating, required this.message, required this.createdAt, this.fromUser, this.toUser, this.requestId});
  final String id, name, message;
  final int rating;
  final DateTime createdAt;
  final String? fromUser, toUser, requestId;
  factory FeedbackM.fromMap(Map<String, dynamic> m) => FeedbackM(
        id: m['id'] as String,
        name: m['name'] ?? '',
        rating: (m['rating'] as num?)?.toInt() ?? 0,
        message: m['message'] ?? '',
        createdAt: _t(m['created_at']),
        fromUser: m['from_user'] as String?,
        toUser: m['to_user'] as String?,
        requestId: m['request_id'] as String?,
      );
}

class GroupM {
  const GroupM({
    required this.id,
    required this.name,
    required this.description,
    required this.isPublic,
    this.creatorId,
    required this.createdAt,
    this.audience = 'everyone',
    this.photoUrl,
    this.areaLat,
    this.areaLng,
    this.areaKm,
  });
  final String id, name, description, audience;
  final bool isPublic;
  final String? creatorId, photoUrl;
  final double? areaLat, areaLng, areaKm;
  final DateTime createdAt;
  factory GroupM.fromMap(Map<String, dynamic> m) => GroupM(
        id: m['id'] as String,
        name: m['name'] ?? '',
        description: m['description'] ?? '',
        isPublic: m['is_public'] ?? true,
        creatorId: m['creator_id'] as String?,
        createdAt: _t(m['created_at']),
        audience: m['audience'] ?? 'everyone',
        photoUrl: m['photo_url'] as String?,
        areaLat: _d(m['area_lat']),
        areaLng: _d(m['area_lng']),
        areaKm: _d(m['area_km']),
      );
}

class GroupMember {
  const GroupMember(this.groupId, this.userId, this.role);
  final String groupId, userId, role;
  bool get isManager => role == 'owner' || role == 'admin';
  factory GroupMember.fromMap(Map<String, dynamic> m) =>
      GroupMember(m['group_id'] as String, m['user_id'] as String, m['role'] ?? 'member');
}

/// A join request (user asks) or an invite (manager asks).
class JoinRequest {
  const JoinRequest(this.id, this.groupId, this.userId, this.kind, this.status);
  final String id, groupId, userId, kind, status;
  factory JoinRequest.fromMap(Map<String, dynamic> m) => JoinRequest(
      m['id'] as String, m['group_id'] as String, m['user_id'] as String, m['kind'] ?? 'request', m['status'] ?? 'pending');
}

/// Used by both the request chat and group chats.
class ChatMessage {
  const ChatMessage({
    required this.id,
    this.senderId,
    this.senderName = '',
    this.kind = 'text',
    this.body = '',
    this.mediaPath,
    this.durationMs,
    required this.createdAt,
    this.readAt,
  });
  final String id, senderName, kind, body;
  final String? senderId, mediaPath;
  final int? durationMs;
  final DateTime createdAt;
  final DateTime? readAt;

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        id: m['id'] as String,
        senderId: m['sender_id'] as String?,
        senderName: m['sender_name'] ?? '',
        kind: m['kind'] ?? 'text',
        body: m['body'] ?? m['content'] ?? '',
        mediaPath: m['media_url'] as String?,
        durationMs: (m['duration_ms'] as num?)?.toInt(),
        createdAt: _t(m['created_at']),
        readAt: m['read_at'] == null ? null : _t(m['read_at']),
      );
}

class EventM {
  const EventM({
    required this.id,
    required this.title,
    required this.description,
    required this.eventDate,
    required this.location,
    required this.organizerName,
    this.imageUrl,
    this.creatorId,
    this.lat,
    this.lng,
    this.capacity,
    this.registered = 0,
    this.cancelled = false,
  });
  final String id, title, description, location, organizerName;
  final DateTime eventDate;
  final String? imageUrl, creatorId;
  final double? lat, lng;
  final int? capacity;
  final int registered;
  final bool cancelled;
  bool get isExpired => eventDate.isBefore(DateTime.now());
  bool get isFull => capacity != null && registered >= capacity!;
  factory EventM.fromMap(Map<String, dynamic> m) => EventM(
        id: m['id'] as String,
        title: m['title'] ?? '',
        description: m['description'] ?? '',
        eventDate: _t(m['event_date']),
        location: m['location'] ?? '',
        organizerName: m['organizer_name'] ?? '',
        imageUrl: m['image_url'] as String?,
        creatorId: m['creator_id'] as String?,
        lat: _d(m['lat']),
        lng: _d(m['lng']),
        capacity: (m['capacity'] as num?)?.toInt(),
        registered: (m['registered_count'] as num?)?.toInt() ?? 0,
        cancelled: m['cancelled'] ?? false,
      );
}

class AwarenessPost {
  const AwarenessPost({required this.id, required this.title, required this.content, required this.category, required this.audience, required this.createdAt, this.imageUrl});
  final String id, title, content, category, audience;
  final String? imageUrl;
  final DateTime createdAt;
  factory AwarenessPost.fromMap(Map<String, dynamic> m) => AwarenessPost(
        id: m['id'] as String,
        title: m['title'] ?? '',
        content: m['content'] ?? '',
        category: m['category'] ?? 'Tip',
        audience: m['audience'] ?? 'All',
        imageUrl: m['image_url'] as String?,
        createdAt: _t(m['created_at']),
      );
}

class AppNotification {
  const AppNotification({required this.id, required this.userId, required this.title, required this.body, required this.type, required this.isRead, required this.createdAt, this.refType, this.refId});
  final String id, userId, title, body, type;
  final bool isRead;
  final DateTime createdAt;
  final String? refType, refId;
  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as String,
        userId: m['user_id'] as String,
        title: m['title'] ?? '',
        body: m['body'] ?? '',
        type: m['type'] ?? 'info',
        isRead: m['is_read'] ?? false,
        createdAt: _t(m['created_at']),
        refType: m['ref_type'] as String?,
        refId: m['ref_id'] as String?,
      );
}

class ReportM {
  const ReportM({required this.id, required this.targetType, required this.targetId, this.ownerId, required this.targetTitle, required this.reason, required this.status, required this.createdAt, this.note});
  final String id, targetType, targetId, targetTitle, reason, status;
  final String? ownerId, note;
  final DateTime createdAt;
  factory ReportM.fromMap(Map<String, dynamic> m) => ReportM(
        id: m['id'] as String,
        targetType: m['target_type'] ?? '',
        targetId: m['target_id'] as String,
        ownerId: m['owner_id'] as String?,
        targetTitle: m['target_title'] ?? '',
        reason: m['reason'] ?? '',
        status: m['status'] ?? 'open',
        createdAt: _t(m['created_at']),
        note: m['note'] as String?,
      );
}

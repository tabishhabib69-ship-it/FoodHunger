import '../../data/models.dart';

/// Screen a notification opens, or null when there is nowhere to go.
String? notificationRoute(AppNotification n, String myId, {PickupRequest? request}) {
  final id = n.refId;
  if (id == null) return null;
  return switch (n.refType) {
    'request' => request == null ? null : requestRoute(request, myId),
    'chat' => '/chat/$id',
    'call' => '/call/$id',
    'group_info' => '/group-info/$id',
    'event' => '/event/$id',
    _ => null,
  };
}

/// Where a request should open for this user.
String requestRoute(PickupRequest r, String myId) {
  if (r.donorId == myId) {
    if (r.isLivePending) return '/review/${r.id}';
    return r.isAccepted || r.status == 'completed' ? '/tracking/${r.id}' : '/donation/${r.foodId}';
  }
  if (r.isLivePending) return '/waiting/${r.id}';
  if (r.isAccepted) return r.receiverConfirmed ? '/live-tracking/${r.id}' : '/receiver-spot/${r.id}';
  if (r.status == 'completed') return '/feedback/${r.id}';
  return '/waiting/${r.id}';
}

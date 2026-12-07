import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// In-app realtime alerts on every screen: a new food request opens the review
/// screen, an incoming call rings, and an interrupted pickup is resumed.
class AppAlerts extends ConsumerStatefulWidget {
  const AppAlerts({super.key, required this.router, required this.navigatorKey, required this.child});
  final GoRouter router;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  ConsumerState<AppAlerts> createState() => _AppAlertsState();
}

class _AppAlertsState extends ConsumerState<AppAlerts> {
  Set<String>? _seen; // null until the first load
  String _user = '';
  bool _resumed = false;

  String get _location => widget.router.routerDelegate.currentConfiguration.uri.path;

  void _onNotifications(List<AppNotification> list) {
    final seen = _seen;
    _seen = {for (final n in list) n.id};
    final recent = DateTime.now().subtract(const Duration(minutes: 2));
    for (final n in list) {
      final fresh = !n.isRead && n.createdAt.isAfter(recent) && (seen == null || !seen.contains(n.id));
      if (!fresh || n.refId == null) continue;
      if (n.type == 'request' && n.refType == 'request') {
        widget.router.push('/review/${n.refId}');
        return;
      }
      if (n.type == 'call' && n.createdAt.isAfter(DateTime.now().subtract(const Duration(seconds: 45)))) {
        _ring(n);
        return;
      }
    }
  }

  Future<void> _ring(AppNotification n) async {
    final context = widget.navigatorKey.currentContext;
    if (context == null || _location.startsWith('/call/')) return;
    ref.read(repoProvider).markNotificationRead(n.id).ignore();
    final answer = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.call),
        title: Text('Incoming call'.tr),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Decline'.tr)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text('Answer'.tr)),
        ],
      ),
    );
    if (answer == null) return;
    widget.router.push('/call/${n.refId}?${answer ? 'answer=1' : 'decline=1'}');
  }

  /// After the app was closed during a pickup, go back to tracking once.
  void _resume(List<PickupRequest> list) {
    if (_resumed) return;
    _resumed = true;
    final r = list.where((r) => r.isAccepted && r.receiverConfirmed).firstOrNull;
    if (r != null && _location == '/home') widget.router.push('/live-tracking/${r.id}');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authStateProvider);
    final uid = ref.read(repoProvider).uid;
    if (uid != _user) {
      _user = uid;
      _seen = null;
      _resumed = false;
    }
    if (uid.isNotEmpty) {
      ref.listen(notificationsProvider, (_, next) {
        final list = next.valueOrNull;
        if (list != null) WidgetsBinding.instance.addPostFrameCallback((_) => _onNotifications(list));
      });
      ref.listen(receiverRequestsProvider, (_, next) {
        final list = next.valueOrNull;
        if (list != null) WidgetsBinding.instance.addPostFrameCallback((_) => _resume(list));
      });
    }
    return widget.child;
  }
}

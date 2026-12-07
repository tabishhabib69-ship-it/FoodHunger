import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Receiver waits for the donor (2 minutes) to accept the request.
class WaitingScreen extends ConsumerWidget {
  const WaitingScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<PickupRequest?>>(requestProvider(requestId), (prev, next) {
      final r = next.valueOrNull;
      if (r != null && r.status == 'accepted' && prev?.valueOrNull?.status != 'accepted') {
        toast(context, '${ref.read(langProvider) == 'ur' ? Strings.of('ur', 'Your request has been accepted!') : 'Your request has been accepted!'} 🎉');
        context.pushReplacement('/receiver-spot/$requestId');
      }
    });

    final reqAsync = ref.watch(requestProvider(requestId));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
      ),
      body: reqAsync.body((r) {
        if (r == null) return const EmptyState('Request not found');
        final failed = r.status == 'rejected' || r.status == 'expired' || r.status == 'cancelled' ||
            (r.isPending && r.expiresAt.isBefore(DateTime.now()));

        if (failed) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.cancel_outlined, size: 80, color: AppColors.red),
                const SizedBox(height: 14),
                Text(r.status == 'rejected' ? 'The donor declined your request' : 'The request expired before the donor answered',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 24),
                PrimaryButton(label: 'Back to home', onPressed: () => context.go('/home')),
              ]),
            ),
          );
        }

        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.hourglass_bottom, size: 90, color: AppColors.orange),
              const SizedBox(height: 16),
              Text(ref.t('Waiting for donor to accept your request'),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text('You will be notified automatically.', style: TextStyle(color: AppColors.textGrey)),
              const SizedBox(height: 24),
              CountdownRing(
                key: ValueKey(r.id),
                expiresAt: r.expiresAt,
                totalSeconds: AppConfig.requestTimeoutSeconds,
                size: 120,
                onExpire: () => ref.read(repoProvider).closeRequest(r, 'expired'),
              ),
              const SizedBox(height: 28),
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
                onPressed: () async {
                  await ref.read(repoProvider).closeRequest(r, 'cancelled');
                  if (context.mounted) context.go('/home');
                },
                child: const Text('Cancel request'),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

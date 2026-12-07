import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../shared/active_pickups.dart';

/// Donor's list of live requests. Tapping one opens the review screen.
class IncomingRequestsScreen extends ConsumerWidget {
  const IncomingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reqs = ref.watch(donorRequestsProvider);
    return AppPage(
      title: ref.t('Incoming Requests'),
      orange: true,
      body: reqs.body((all) {
        final pending = all.where((r) => r.isLivePending).toList()..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
        final accepted = all.where((r) => r.isAccepted).toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (pending.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(children: [
                Icon(Icons.hourglass_empty, size: 70, color: AppColors.orange.withValues(alpha: .5)),
                const SizedBox(height: 8),
                Text(ref.t('No requests yet'), style: const TextStyle(color: AppColors.textGrey)),
              ]),
            ),
          for (final r in pending) RequestRow(r),
          if (accepted.isNotEmpty) ...[
            SectionTitle(ref.t('Accepted - in progress')),
            for (final r in accepted) RequestRow(r),
          ],
        ]);
      }),
    );
  }
}

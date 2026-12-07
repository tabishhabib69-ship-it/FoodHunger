import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

final _registrationsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, id) => ref.watch(repoProvider).registrations(id));

/// Organiser's list of who registered.
class EventRegistrationsScreen extends ConsumerWidget {
  const EventRegistrationsScreen({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_registrationsProvider(eventId));
    final list = async.valueOrNull ?? const <Map<String, dynamic>>[];
    return AppPage(
      title: ref.t('Registrations'),
      fallback: '/event/$eventId',
      orange: true,
      actions: [
        if (list.isNotEmpty)
          IconButton(
            tooltip: 'Copy names'.tr,
            icon: const Icon(Icons.copy),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: list.map((r) => r['full_name'] ?? '').join('\n')));
              if (context.mounted) toast(context, 'Names copied'.tr);
            },
          ),
      ],
      body: async.body((rows) {
        if (rows.isEmpty) return EmptyState('No registrations yet'.tr, icon: Icons.people_outline);
        return ListView(padding: const EdgeInsets.all(16), children: [
          for (final r in rows)
            AppCard(
              child: Row(children: [
                Avatar(name: (r['full_name'] ?? '') as String),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((r['full_name'] ?? '') as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text((r['phone'] ?? '') as String, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                    Text((r['email'] ?? '') as String, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                  ]),
                ),
              ]),
            ),
        ]);
      }),
    );
  }
}

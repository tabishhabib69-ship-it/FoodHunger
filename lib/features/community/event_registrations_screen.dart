import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class EventRegistrationsScreen extends ConsumerWidget {
  const EventRegistrationsScreen({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: orangeAppBar('Registrations'),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ref.read(repoProvider).registrations(eventId),
        builder: (_, snap) {
          if (snap.hasError) return Center(child: Text(errText(snap.error!)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.orange));
          final list = snap.data!;
          if (list.isEmpty) return const EmptyState('No registrations yet', icon: Icons.people_outline);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final r = list[i];
              return AppCard(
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
              );
            },
          );
        },
      ),
    );
  }
}

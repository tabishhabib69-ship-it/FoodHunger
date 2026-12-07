import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class AdminHome extends ConsumerWidget {
  const AdminHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(profileProvider).valueOrNull;
    final lang = ref.watch(langProvider);

    Widget tile(IconData icon, String label, String route) => AppCard(
          onTap: () => context.push(route),
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            CircleAvatar(radius: 28, backgroundColor: AppColors.orange.withOpacity(.15), child: Icon(icon, size: 28, color: AppColors.orange)),
            const SizedBox(height: 12),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        );

    return Scaffold(
      appBar: orangeAppBar(
        ref.t('Admin Panel'),
        actions: [
          TextButton(
            onPressed: () => ref.read(langProvider.notifier).state = lang == 'en' ? 'ur' : 'en',
            child: Text(lang == 'en' ? 'اردو' : 'English', style: const TextStyle(color: Colors.white)),
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: () => ref.read(repoProvider).signOut()),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${ref.t('Hello')} ${me?.fullName ?? 'Admin'},', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Manage users, monitor donations and moderate content.', style: TextStyle(color: AppColors.textGrey)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 0,
          childAspectRatio: 1.05,
          children: [
            tile(Icons.people_alt_outlined, ref.t('User Management'), '/admin/users'),
            tile(Icons.insights_outlined, ref.t('Reports & Analytics'), '/admin/reports'),
            tile(Icons.flag_outlined, ref.t('Red Flags & Reports'), '/admin/red-flags'),
            tile(Icons.lightbulb_outline, ref.t('Awareness Posts'), '/admin/awareness'),
          ],
        ),
      ]),
    );
  }
}

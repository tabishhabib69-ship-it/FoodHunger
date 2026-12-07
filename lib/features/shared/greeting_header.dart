import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

/// "Hello <name>," + location + notification bell + avatar menu.
class GreetingHeader extends ConsumerWidget {
  const GreetingHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider).valueOrNull;
    final unread = ref.watch(unreadCountProvider);
    final lang = ref.watch(langProvider);
    final loc = (p == null || p.locationLabel.isEmpty) ? ref.t('Set your location in Hungerspot') : p.locationLabel;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${ref.t('Hello')} ${p?.fullName ?? ''}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.location_on, size: 15, color: AppColors.orange),
              const SizedBox(width: 3),
              Expanded(child: Text(loc, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 12))),
            ]),
          ]),
        ),
        IconButton(
          tooltip: ref.t('Notifications'),
          onPressed: () => context.push('/notifications'),
          icon: Badge(
            label: Text('$unread'),
            isLabelVisible: unread > 0,
            child: const Icon(Icons.notifications_none, size: 26),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: ref.t('Menu'),
          onSelected: (v) async {
            if (v == 'profile') {
              context.push('/profile');
            } else if (v == 'lang') {
              await setLanguage(ref, lang == 'en' ? 'ur' : 'en');
            } else if (v == 'aware') {
              context.push('/awareness');
            } else if (v == 'logout') {
              ref.read(shellTabProvider.notifier).state = 0;
              await runAction(context, () => ref.read(repoProvider).signOut());
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'profile', child: Text(ref.t('My profile'))),
            PopupMenuItem(value: 'lang', child: Text(lang == 'en' ? 'اردو' : 'English')),
            PopupMenuItem(value: 'aware', child: Text(ref.t('Awareness & Advocacy'))),
            PopupMenuItem(value: 'logout', child: Text(ref.t('Logout'))),
          ],
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Avatar(url: p?.avatarUrl, name: p?.fullName ?? '', radius: 20),
          ),
        ),
      ]),
    );
  }
}

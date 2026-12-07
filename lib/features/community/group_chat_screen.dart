import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../chat/chat_view.dart';

class GroupChatScreen extends ConsumerWidget {
  const GroupChatScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(groupsProvider).valueOrNull?.where((g) => g.id == groupId).firstOrNull;
    final members = ref.watch(groupMembersProvider);
    final repo = ref.read(repoProvider);
    final me = ref.watch(profileProvider).valueOrNull;

    return AppPage(
      title: group?.name ?? ref.t('Groups'),
      maxWidth: 800,
      orange: true,
      actions: [
        IconButton(tooltip: 'Group info'.tr, icon: const Icon(Icons.info_outline), onPressed: () => context.push('/group-info/$groupId')),
      ],
      body: members.body((all) {
        if (!all.any((m) => m.groupId == groupId && m.userId == repo.uid)) {
          return EmptyState('Only members can read this chat'.tr, icon: Icons.lock_outline);
        }
        return ChatView(
          messages: ref.watch(groupMessagesProvider(groupId)),
          mediaFolder: 'group/$groupId',
          showSenders: true,
          onSend: ({required kind, body, mediaPath, durationMs}) => repo.sendGroupMessage(groupId, me?.fullName ?? '',
              kind: kind, body: body, mediaPath: mediaPath, durationMs: durationMs),
        );
      }),
    );
  }
}

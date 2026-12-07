import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../data/providers.dart';

/// Opens a request's chat and shows how many messages are unread.
class ChatButton extends ConsumerWidget {
  const ChatButton(this.requestId, {super.key});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myId = ref.read(repoProvider).uid;
    final unread = ref
            .watch(requestMessagesProvider(requestId))
            .valueOrNull
            ?.where((m) => m.senderId != myId && m.readAt == null)
            .length ??
        0;
    return IconButton(
      tooltip: 'Chat'.tr,
      onPressed: () => context.push('/chat/$requestId'),
      icon: Badge(
        label: Text('$unread'),
        isLabelVisible: unread > 0,
        child: const Icon(Icons.chat_bubble_outline, color: AppColors.orange),
      ),
    );
  }
}

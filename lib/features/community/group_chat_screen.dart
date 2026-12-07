import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class GroupChatScreen extends ConsumerStatefulWidget {
  const GroupChatScreen({super.key, required this.groupId});
  final String groupId;
  @override
  ConsumerState<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends ConsumerState<GroupChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final me = ref.read(profileProvider).valueOrNull;
    _ctrl.clear();
    try {
      await ref.read(repoProvider).sendMessage(widget.groupId, me?.fullName ?? '', text);
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = ref.watch(groupProvider(widget.groupId));
    final msgs = ref.watch(messagesProvider(widget.groupId));
    final uid = ref.read(repoProvider).uid;

    ref.listen(messagesProvider(widget.groupId), (_, __) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });
    });

    return Scaffold(
      appBar: orangeAppBar(
        group.valueOrNull?.name ?? 'Group',
        actions: [IconButton(icon: const Icon(Icons.info_outline), onPressed: () => context.push('/group-info/${widget.groupId}'))],
      ),
      body: Column(children: [
        Expanded(
          child: msgs.body((list) {
            if (list.isEmpty) return const EmptyState('No messages yet. Say hello! 👋', icon: Icons.chat_bubble_outline);
            return ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final m = list[i];
                final mine = m.senderId == uid;
                return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .75),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: mine ? AppColors.orange : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (!mine) Text(m.senderName, style: const TextStyle(color: AppColors.deepOrange, fontSize: 11, fontWeight: FontWeight.w700)),
                      Text(m.content, style: TextStyle(color: mine ? Colors.white : AppColors.textDark)),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(fmtTime(m.createdAt), style: TextStyle(fontSize: 9, color: mine ? Colors.white70 : AppColors.textGrey)),
                      ),
                    ]),
                  ),
                );
              },
            );
          }),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(children: [
              Expanded(child: TextField(controller: _ctrl, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Type a message…'))),
              const SizedBox(width: 8),
              IconButton.filled(style: IconButton.styleFrom(backgroundColor: AppColors.orange), onPressed: _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}

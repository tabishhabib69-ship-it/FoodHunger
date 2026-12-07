import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class GroupInfoScreen extends ConsumerStatefulWidget {
  const GroupInfoScreen({super.key, required this.groupId});
  final String groupId;
  @override
  ConsumerState<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends ConsumerState<GroupInfoScreen> {
  late Future<List<Map<String, dynamic>>> _members;

  @override
  void initState() {
    super.initState();
    _members = ref.read(repoProvider).groupMembersDetail(widget.groupId);
  }

  Future<void> _editDesc(String current) async {
    final c = TextEditingController(text: current);
    await showDialog(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('Edit description'),
        content: TextField(controller: c, maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white),
            onPressed: () async {
              await ref.read(repoProvider).updateGroupDescription(widget.groupId, c.text.trim());
              ref.invalidate(groupProvider(widget.groupId));
              if (dctx.mounted) Navigator.pop(dctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final group = ref.watch(groupProvider(widget.groupId));
    final uid = ref.read(repoProvider).uid;

    return Scaffold(
      body: group.body((g) {
        final isAdmin = g.creatorId == uid;
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _members,
          builder: (_, snap) {
            final members = snap.data ?? [];
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Container(
                  color: AppColors.orange,
                  padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 16, 28),
                  child: Column(children: [
                    Align(alignment: AlignmentDirectional.centerStart, child: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => context.pop())),
                    const CircleAvatar(radius: 44, backgroundColor: Colors.white, child: Icon(Icons.groups, size: 48, color: AppColors.orange)),
                    const SizedBox(height: 10),
                    Text(g.name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    Text('${members.length} members', style: const TextStyle(color: Colors.white70)),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    AppCard(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.info_outline, color: AppColors.orange),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('Description', style: TextStyle(color: AppColors.textGrey, fontSize: 12)),
                            Text(g.description.isEmpty ? '—' : g.description),
                          ]),
                        ),
                        if (isAdmin) TextButton(onPressed: () => _editDesc(g.description), child: const Text('Edit')),
                      ]),
                    ),
                    SectionTitle('${members.length} Members'),
                    for (final m in members)
                      AppCard(
                        child: Row(children: [
                          Avatar(url: m['user']?['avatar_url'] as String?, name: (m['user']?['full_name'] ?? '') as String),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text((m['user']?['full_name'] ?? '') as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text((m['user']?['address'] ?? '') as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                            ]),
                          ),
                          if (m['role'] == 'admin')
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: AppColors.orange.withOpacity(.15), borderRadius: BorderRadius.circular(10)),
                              child: const Text('Admin', style: TextStyle(color: AppColors.orange, fontSize: 10, fontWeight: FontWeight.w700)),
                            ),
                        ]),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(48)),
                      onPressed: () async {
                        await ref.read(repoProvider).leaveGroup(widget.groupId);
                        if (context.mounted) context.go('/home');
                      },
                      icon: const Icon(Icons.exit_to_app),
                      label: const Text('Leave group'),
                    ),
                    if (!isAdmin)
                      TextButton.icon(
                        onPressed: () => _reportGroup(g.id, g.name, g.creatorId),
                        icon: const Icon(Icons.flag_outlined, color: AppColors.textGrey),
                        label: const Text('Report group', style: TextStyle(color: AppColors.textGrey)),
                      ),
                  ]),
                ),
              ),
            ]);
          },
        );
      }),
    );
  }

  Future<void> _reportGroup(String id, String name, String? ownerId) async {
    String reason = reportReasons.first;
    await showDialog(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setS) => AlertDialog(
          title: const Text('Report group'),
          content: DropdownButtonFormField<String>(
            value: reason,
            isExpanded: true,
            items: reportReasons.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (v) => setS(() => reason = v ?? reason),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white),
              onPressed: () async {
                await ref.read(repoProvider).report(targetType: 'group', targetId: id, ownerId: ownerId, title: name, reason: reason);
                if (dctx.mounted) Navigator.pop(dctx);
                if (mounted) toast(context, 'Reported. Thank you!');
              },
              child: const Text('Report'),
            ),
          ],
        ),
      ),
    );
  }
}

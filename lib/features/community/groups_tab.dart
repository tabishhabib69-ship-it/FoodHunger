import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class GroupsTab extends ConsumerStatefulWidget {
  const GroupsTab({super.key});
  @override
  ConsumerState<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends ConsumerState<GroupsTab> {
  bool _mineOnly = false;

  Future<void> _newGroup() async {
    final name = TextEditingController();
    final desc = TextEditingController();
    bool isPublic = true;
    await showDialog(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setS) => AlertDialog(
          title: const Text('New Group'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(hintText: 'Group name')),
            const SizedBox(height: 10),
            TextField(controller: desc, maxLines: 2, decoration: const InputDecoration(hintText: 'Description')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.orange,
              title: Text(isPublic ? 'Public group' : 'Private group'),
              value: isPublic,
              onChanged: (v) => setS(() => isPublic = v),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx), child: Text(ref.t('Cancel'))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white),
              onPressed: () async {
                if (name.text.trim().isEmpty) return;
                try {
                  await ref.read(repoProvider).createGroup(name.text.trim(), desc.text.trim(), isPublic);
                  if (dctx.mounted) Navigator.pop(dctx);
                } catch (e) {
                  if (dctx.mounted) toast(dctx, errText(e), error: true);
                }
              },
              child: Text(ref.t('Add')),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    desc.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(groupsProvider);
    final members = ref.watch(groupMembersProvider).valueOrNull ?? [];
    final uid = ref.read(repoProvider).uid;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.orange, side: const BorderSide(color: AppColors.orange), minimumSize: const Size.fromHeight(44)),
              onPressed: _newGroup,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(ref.t('New Group')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _mineOnly
                ? ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(44)),
                    onPressed: () => setState(() => _mineOnly = false),
                    icon: const Icon(Icons.groups),
                    label: Text(ref.t('My Groups')),
                  )
                : OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.orange, side: const BorderSide(color: AppColors.orange), minimumSize: const Size.fromHeight(44)),
                    onPressed: () => setState(() => _mineOnly = true),
                    icon: const Icon(Icons.groups_outlined),
                    label: Text(ref.t('My Groups')),
                  ),
          ),
        ]),
      ),
      Expanded(
        child: groups.body((all) {
          final myIds = members.where((m) => m.userId == uid).map((m) => m.groupId).toSet();
          final list = _mineOnly ? all.where((g) => myIds.contains(g.id)).toList() : all;
          if (list.isEmpty) return EmptyState(_mineOnly ? 'You have not joined any group yet' : 'No groups yet', icon: Icons.groups_outlined);
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final GroupM g = list[i];
              final count = members.where((m) => m.groupId == g.id).length;
              final isMember = myIds.contains(g.id);
              final isCreator = g.creatorId == uid;
              return AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: AppColors.green.withOpacity(.2), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.groups, color: AppColors.green),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 4),
                        Wrap(spacing: 6, children: [
                          _chip(g.isPublic ? 'Public' : 'Private', AppColors.orange),
                          if (isCreator) _chip('Creator', AppColors.green),
                        ]),
                      ]),
                    ),
                  ]),
                  if (g.description.isNotEmpty)
                    Padding(padding: const EdgeInsets.only(top: 8), child: Text(g.description, style: const TextStyle(color: AppColors.textGrey, fontSize: 12))),
                  const SizedBox(height: 10),
                  Row(children: [
                    const Icon(Icons.people_outline, size: 18, color: AppColors.textGrey),
                    const SizedBox(width: 4),
                    Text('$count members', style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                    const Spacer(),
                    if (isMember)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white),
                        onPressed: () => context.push('/group/${g.id}'),
                        icon: const Icon(Icons.chat_bubble_outline, size: 16),
                        label: Text(ref.t('Open Chat')),
                      )
                    else if (g.isPublic)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: AppColors.orange),
                        onPressed: () async {
                          try {
                            await ref.read(repoProvider).joinGroup(g.id);
                          } catch (e) {
                            if (context.mounted) toast(context, errText(e), error: true);
                          }
                        },
                        child: const Text('Join'),
                      )
                    else
                      const Text('Private', style: TextStyle(color: AppColors.textGrey)),
                  ]),
                ]),
              );
            },
          );
        }),
      ),
    ]);
  }

  Widget _chip(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: c.withOpacity(.15), borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700)),
      );
}

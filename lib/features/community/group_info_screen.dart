import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/report.dart';
import 'groups_tab.dart';

/// Public profiles for a comma separated list of user ids.
final _profilesProvider = FutureProvider.autoDispose.family<Map<String, Profile>, String>(
    (ref, ids) => ref.watch(repoProvider).publicProfiles(ids.isEmpty ? const [] : ids.split(',')));

class GroupInfoScreen extends ConsumerWidget {
  const GroupInfoScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(groupsProvider);
    final allMembers = ref.watch(groupMembersProvider).valueOrNull ?? const <GroupMember>[];
    final requests = (ref.watch(joinRequestsProvider).valueOrNull ?? const <JoinRequest>[]).where((q) => q.groupId == groupId).toList();
    final repo = ref.read(repoProvider);
    final uid = repo.uid;

    return AppPage(
      title: ref.t('Group info'),
      orange: true,
      body: groups.body((all) {
        final g = all.where((g) => g.id == groupId).firstOrNull;
        if (g == null) return EmptyState('Group not found'.tr);
        final members = allMembers.where((m) => m.groupId == groupId).toList()
          ..sort((a, b) => _rank(a.role).compareTo(_rank(b.role)));
        final me = members.where((m) => m.userId == uid).firstOrNull;
        final manager = me?.isManager ?? false;
        final myRequest = requests.where((q) => q.userId == uid).firstOrNull;
        final waiting = manager ? requests.where((q) => q.userId != uid).toList() : const <JoinRequest>[];
        final ids = {...members.map((m) => m.userId), ...waiting.map((q) => q.userId)}.toList()..sort();
        final people = ref.watch(_profilesProvider(ids.join(','))).valueOrNull ?? const <String, Profile>{};
        String nameOf(String id) => people[id]?.fullName ?? '…';

        return ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: NetImage(g.photoUrl, width: 96, height: 96, radius: 48, icon: Icons.groups)),
          const SizedBox(height: 10),
          Text(g.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 4, children: [
            StatusChip('pending', label: (g.isPublic ? 'Public' : 'Private').tr),
            StatusChip('accepted', label: audienceLabel(g.audience)),
            if (g.areaKm != null) StatusChip('in_progress', label: 'Within {d}'.trf({'d': fmtKm(g.areaKm!)})),
          ]),
          if (g.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(g.description, textAlign: TextAlign.center)),
          const SizedBox(height: 14),
          if (me != null)
            PrimaryButton(label: ref.t('Open Chat'), icon: Icons.chat_bubble_outline, onPressed: () => context.push('/group/$groupId'))
          else if (myRequest?.kind == 'request')
            PrimaryButton(label: 'Request sent'.tr, onPressed: null)
          else
            PrimaryButton(
              label: (myRequest != null
                      ? 'Accept invite'
                      : g.isPublic
                          ? 'Join'
                          : 'Ask to join')
                  .tr,
              onPressed: () => runAction(context, () => repo.joinGroup(groupId)),
            ),
          if (waiting.isNotEmpty) ...[
            SectionTitle('Join requests and invites'.tr),
            for (final q in waiting)
              AppCard(
                child: Row(children: [
                  Avatar(url: people[q.userId]?.avatarUrl, name: nameOf(q.userId)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(nameOf(q.userId))),
                  if (q.kind == 'invite')
                    Text('Invited'.tr, style: const TextStyle(color: AppColors.textGrey))
                  else ...[
                    IconButton(
                      tooltip: 'Decline'.tr,
                      onPressed: () => runAction(context, () => repo.respondJoinRequest(q.id, false)),
                      icon: const Icon(Icons.close, color: AppColors.red),
                    ),
                    IconButton(
                      tooltip: 'Accept'.tr,
                      onPressed: () => runAction(context, () => repo.respondJoinRequest(q.id, true)),
                      icon: const Icon(Icons.check, color: AppColors.green),
                    ),
                  ],
                ]),
              ),
          ],
          SectionTitle('{n} members'.trf({'n': members.length})),
          if (manager)
            OutlinedButton.icon(
              onPressed: () => showDialog<void>(context: context, builder: (_) => _InviteDialog(groupId)),
              icon: const Icon(Icons.person_add_alt),
              label: Text('Invite people'.tr),
            ),
          const SizedBox(height: 8),
          for (final m in members)
            AppCard(
              child: Row(children: [
                Avatar(url: people[m.userId]?.avatarUrl, name: nameOf(m.userId)),
                const SizedBox(width: 12),
                Expanded(child: Text(nameOf(m.userId), style: const TextStyle(fontWeight: FontWeight.w600))),
                if (m.role != 'member') StatusChip('pending', label: (m.role == 'owner' ? 'Owner' : 'Admin').tr),
                if (m.userId != uid) _memberMenu(context, ref, m, me, nameOf(m.userId)),
              ]),
            ),
          const SizedBox(height: 8),
          if (manager)
            OutlinedButton.icon(
              onPressed: () => context.push('/group-edit/$groupId'),
              icon: const Icon(Icons.edit_outlined),
              label: Text('Edit group'.tr),
            ),
          if (me != null && me.role != 'owner')
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
              onPressed: () async {
                if (!await confirmDialog(context, 'Leave this group?'.tr) || !context.mounted) return;
                final ok = await runAction(context, () => repo.leaveGroup(groupId), done: 'You left the group'.tr);
                if (ok && context.mounted) context.go('/home');
              },
              icon: const Icon(Icons.exit_to_app),
              label: Text('Leave group'.tr),
            ),
          if (me?.role == 'owner')
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
              onPressed: () async {
                if (!await confirmDialog(context, 'Delete this group?'.tr, message: 'All its messages will be removed.'.tr) ||
                    !context.mounted) {
                  return;
                }
                final ok = await runAction(context, () => repo.deleteGroup(groupId), done: 'Group deleted'.tr);
                if (ok && context.mounted) context.go('/home');
              },
              icon: const Icon(Icons.delete_outline),
              label: Text('Delete group'.tr),
            ),
          if (me?.role != 'owner')
            TextButton.icon(
              onPressed: () => reportContent(context, ref, type: 'group', id: g.id, ownerId: g.creatorId, title: g.name),
              icon: const Icon(Icons.flag_outlined, color: AppColors.textGrey),
              label: Text('Report group'.tr, style: const TextStyle(color: AppColors.textGrey)),
            ),
        ]);
      }),
    );
  }

  static int _rank(String role) => role == 'owner' ? 0 : (role == 'admin' ? 1 : 2);

  Widget _memberMenu(BuildContext context, WidgetRef ref, GroupMember m, GroupMember? me, String name) {
    final canRemove = (me?.role == 'owner' && m.role != 'owner') || (me?.role == 'admin' && m.role == 'member');
    final canPromote = me?.role == 'owner' && m.role != 'owner';
    return PopupMenuButton<String>(
      onSelected: (v) async {
        final repo = ref.read(repoProvider);
        if (v == 'remove') {
          if (!await confirmDialog(context, 'Remove {name}?'.trf({'name': name})) || !context.mounted) return;
          await runAction(context, () => repo.removeMember(groupId, m.userId));
        } else if (v == 'role') {
          await runAction(context, () => repo.setMemberRole(groupId, m.userId, m.role == 'admin' ? 'member' : 'admin'));
        } else {
          await reportContent(context, ref, type: 'user', id: m.userId, ownerId: m.userId, title: name);
        }
      },
      itemBuilder: (_) => [
        if (canPromote) PopupMenuItem(value: 'role', child: Text((m.role == 'admin' ? 'Make member' : 'Make admin').tr)),
        if (canRemove) PopupMenuItem(value: 'remove', child: Text('Remove from group'.tr)),
        PopupMenuItem(value: 'report', child: Text('Report user'.tr)),
      ],
    );
  }
}

class _InviteDialog extends ConsumerStatefulWidget {
  const _InviteDialog(this.groupId);
  final String groupId;
  @override
  ConsumerState<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends ConsumerState<_InviteDialog> {
  final _query = TextEditingController();
  List<Profile>? _results;
  final _invited = <String>{};

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_query.text.trim().length < 3) return toast(context, 'Type at least 3 letters'.tr, error: true);
    await runAction(context, () async {
      final r = await ref.read(repoProvider).searchUsers(_query.text.trim());
      if (mounted) setState(() => _results = r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return AlertDialog(
      title: Text('Invite people'.tr),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                labelText: 'Name or email'.tr,
                suffixIcon: IconButton(onPressed: _search, icon: const Icon(Icons.search)),
              ),
            ),
            if (results != null && results.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('Nobody found'.tr)),
            for (final u in results ?? const <Profile>[])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Avatar(url: u.avatarUrl, name: u.fullName),
                title: Text(u.fullName),
                subtitle: Text(u.role.tr),
                trailing: _invited.contains(u.id)
                    ? const Icon(Icons.check, color: AppColors.green)
                    : TextButton(
                        onPressed: () async {
                          final ok = await runAction(context, () => ref.read(repoProvider).invite(widget.groupId, u.id));
                          if (ok && mounted) setState(() => _invited.add(u.id));
                        },
                        child: Text('Invite'.tr),
                      ),
              ),
          ]),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('Close'.tr))],
    );
  }
}

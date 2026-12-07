import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

String audienceLabel(String a) => switch (a) {
      'donors' => 'Donors only'.tr,
      'receivers' => 'Receivers only'.tr,
      _ => 'Everyone'.tr,
    };

class GroupsTab extends ConsumerStatefulWidget {
  const GroupsTab({super.key});
  @override
  ConsumerState<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends ConsumerState<GroupsTab> {
  bool _mineOnly = false;

  @override
  Widget build(BuildContext context) {
    ref.watch(langProvider);
    final groups = ref.watch(groupsProvider);
    final members = ref.watch(groupMembersProvider).valueOrNull ?? const <GroupMember>[];
    final requests = ref.watch(joinRequestsProvider).valueOrNull ?? const <JoinRequest>[];
    final uid = ref.read(repoProvider).uid;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, children: [
          OutlinedButton.icon(
            onPressed: () => context.push('/group-new'),
            icon: const Icon(Icons.add_circle_outline),
            label: Text(ref.t('New Group')),
          ),
          FilterChip(label: Text(ref.t('My Groups')), selected: _mineOnly, onSelected: (v) => setState(() => _mineOnly = v)),
        ]),
      ),
      Expanded(
        child: groups.body((all) {
          final mine = {for (final m in members.where((m) => m.userId == uid)) m.groupId: m};
          final list = _mineOnly ? all.where((g) => mine.containsKey(g.id)).toList() : all;
          if (list.isEmpty) {
            return SingleChildScrollView(
              child: EmptyState((_mineOnly ? 'You have not joined any group yet' : 'No groups yet').tr, icon: Icons.groups_outlined),
            );
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            CardGrid(children: [
              for (final g in list)
                _GroupCard(
                  g,
                  count: members.where((m) => m.groupId == g.id).length,
                  me: mine[g.id],
                  myRequest: requests.where((q) => q.groupId == g.id && q.userId == uid).firstOrNull,
                  waiting: requests.where((q) => q.groupId == g.id && q.kind == 'request' && q.userId != uid).length,
                ),
            ]),
          ]);
        }),
      ),
    ]);
  }
}

class _GroupCard extends ConsumerWidget {
  const _GroupCard(this.g, {required this.count, this.me, this.myRequest, required this.waiting});
  final GroupM g;
  final int count, waiting;
  final GroupMember? me;
  final JoinRequest? myRequest;

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    String? result;
    final ok = await runAction(context, () async => result = await ref.read(repoProvider).joinGroup(g.id));
    if (ok && context.mounted) toast(context, (result == 'requested' ? 'Join request sent' : 'You joined the group').tr);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = myRequest;
    Widget action;
    if (me != null) {
      action = FilledButton.icon(
        onPressed: () => context.push('/group/${g.id}'),
        icon: const Icon(Icons.chat_bubble_outline, size: 16),
        label: Text('Open Chat'.tr),
      );
    } else if (q?.kind == 'invite') {
      action = Wrap(spacing: 6, children: [
        TextButton(
          onPressed: () => runAction(context, () => ref.read(repoProvider).respondJoinRequest(q!.id, false)),
          child: Text('Decline'.tr),
        ),
        FilledButton(onPressed: () => _join(context, ref), child: Text('Accept invite'.tr)),
      ]);
    } else if (q != null) {
      action = OutlinedButton(onPressed: null, child: Text('Request sent'.tr));
    } else {
      action = OutlinedButton(onPressed: () => _join(context, ref), child: Text((g.isPublic ? 'Join' : 'Ask to join').tr));
    }

    return AppCard(
      margin: EdgeInsets.zero,
      onTap: () => context.push('/group-info/${g.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          NetImage(g.photoUrl, width: 52, height: 52, radius: 12, icon: Icons.groups),
          const SizedBox(width: 12),
          Expanded(child: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
          if (waiting > 0) Badge(label: Text('$waiting'), child: const Icon(Icons.person_add_alt, color: AppColors.orange)),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [
          StatusChip('pending', label: (g.isPublic ? 'Public' : 'Private').tr),
          StatusChip('accepted', label: audienceLabel(g.audience)),
          if (g.areaKm != null) StatusChip('in_progress', label: 'Within {d}'.trf({'d': fmtKm(g.areaKm!)})),
          if (me?.role == 'owner') StatusChip('completed', label: 'Owner'.tr),
        ]),
        if (g.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(g.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
          ),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('{n} members'.trf({'n': count}), style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
          action,
        ]),
      ]),
    );
  }
}

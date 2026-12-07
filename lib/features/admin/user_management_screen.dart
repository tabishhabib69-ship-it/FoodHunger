import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});
  @override
  ConsumerState<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  late Future<List<Profile>> _future;
  final _search = TextEditingController();
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _future = ref.read(repoProvider).allProfiles();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _toggleBlock(Profile p) async {
    try {
      await ref.read(repoProvider).setBlocked(p.id, !p.isBlocked);
      if (mounted) {
        toast(context, (p.isBlocked ? 'User unblocked' : 'User blocked').tr);
        setState(_load);
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  Future<void> _toggleVerify(Profile p) async {
    final ok = await runAction(context, () => ref.read(repoProvider).setVerified(p.id, !p.isVerified));
    if (ok && mounted) setState(_load);
  }

  void _stats(Profile p) {
    final repo = ref.read(repoProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => FutureBuilder<Map<String, int>>(
        future: p.isDonor ? repo.donorStats(p.id) : repo.receiverStats(p.id),
        builder: (_, snap) {
          final s = snap.data;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(p.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(p.isDonor ? 'Donation stats'.tr : 'Request stats'.tr, style: const TextStyle(color: AppColors.textGrey)),
              const SizedBox(height: 16),
              if (s == null)
                const CircularProgressIndicator(color: AppColors.orange)
              else
                Row(children: [
                  _stat('Total'.tr, s['total']!, AppColors.orange),
                  _stat('Done'.tr, s['done']!, AppColors.green),
                  _stat('Pending'.tr, s['pending']!, AppColors.purple),
                ]),
              const SizedBox(height: 12),
            ]),
          );
        },
      ),
    );
  }

  Widget _stat(String label, int v, Color c) => Expanded(
        child: Column(children: [
          Text('$v', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c)),
          Text(label, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Profile>>(
      future: _future,
      builder: (_, snap) {
        final all = snap.data ?? [];
        final donors = all.where((p) => p.isDonor).toList();
        final receivers = all.where((p) => p.isReceiver).toList();

        Widget list(List<Profile> src) {
          final items = src.where((p) {
            final q = _q.toLowerCase();
            return q.isEmpty || p.fullName.toLowerCase().contains(q) || p.email.toLowerCase().contains(q) || p.address.toLowerCase().contains(q);
          }).toList();
          if (snap.hasError) return Center(child: Text(errText(snap.error!)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.orange));
          if (items.isEmpty) return EmptyState('No users found'.tr, icon: Icons.person_search);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final p = items[i];
              return AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Avatar(url: p.avatarUrl, name: p.fullName, radius: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(child: Text(p.fullName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                          if (p.isVerified) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified, size: 16, color: AppColors.blue)),
                        ]),
                        Text(p.userType.tr, style: const TextStyle(color: AppColors.orange, fontSize: 12)),
                      ]),
                    ),
                    IconButton(
                      tooltip: p.isVerified ? 'Remove verification'.tr : 'Verify'.tr,
                      onPressed: () => _toggleVerify(p),
                      icon: Icon(p.isVerified ? Icons.verified : Icons.verified_outlined, color: AppColors.blue),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text('📞 ${p.phone}', style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
                  Text('✉️ ${p.email}', style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
                  Text('📍 ${p.address}', style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: p.isBlocked ? AppColors.green : AppColors.red),
                        onPressed: () => _toggleBlock(p),
                        icon: Icon(p.isBlocked ? Icons.lock_open : Icons.block, size: 18),
                        label: Text(p.isBlocked ? ref.t('Unblock') : ref.t('Block')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white),
                        onPressed: () => _stats(p),
                        icon: const Icon(Icons.volunteer_activism, size: 18),
                        label: Text('Donations'.tr),
                      ),
                    ),
                  ]),
                ]),
              );
            },
          );
        }

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: orangeAppBar(
              ref.t('User Management'),
              leading: BackButton(onPressed: () => goBack(context)),
              bottom: TabBar(
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: [Tab(text: 'Donors ({n})'.trf({'n': donors.length})), Tab(text: 'Receivers ({n})'.trf({'n': receivers.length}))],
              ),
            ),
            body: Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _q = v),
                  decoration: InputDecoration(hintText: 'Search by name, email or address…'.tr, prefixIcon: const Icon(Icons.search, color: AppColors.orange)),
                ),
              ),
              Expanded(child: TabBarView(children: [list(donors), list(receivers)])),
            ]),
          ),
        );
      },
    );
  }
}

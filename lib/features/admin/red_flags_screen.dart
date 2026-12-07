import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class RedFlagsScreen extends ConsumerStatefulWidget {
  const RedFlagsScreen({super.key});
  @override
  ConsumerState<RedFlagsScreen> createState() => _RedFlagsScreenState();
}

class _RedFlagsScreenState extends ConsumerState<RedFlagsScreen> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final repo = ref.read(repoProvider);
    _future = Future.wait<dynamic>([repo.reports('open'), repo.allProfiles(), repo.removalLog()]);
  }

  Future<void> _act(Future<void> Function() fn, String ok) async {
    try {
      await fn();
      if (mounted) {
        toast(context, ok);
        setState(_load);
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(repoProvider);
    return FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (_, snap) {
        final reports = snap.hasData ? snap.data![0] as List<ReportM> : <ReportM>[];
        final blocked = snap.hasData ? (snap.data![1] as List<Profile>).where((p) => p.isBlocked).toList() : <Profile>[];
        final log = snap.hasData ? snap.data![2] as List<AppNotification> : <AppNotification>[];

        Widget body(Widget Function() build) {
          if (snap.hasError) return Center(child: Text(errText(snap.error!)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.orange));
          return build();
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: orangeAppBar(
              ref.t('Red Flags & Reports'),
              leading: BackButton(onPressed: () => goBack(context)),
              bottom: TabBar(
                isScrollable: true,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: [
                  Tab(text: 'Reported ({n})'.trf({'n': reports.length})),
                  Tab(text: 'Blocked ({n})'.trf({'n': blocked.length})),
                  Tab(text: 'Deleted Log ({n})'.trf({'n': log.length})),
                ],
              ),
            ),
            body: TabBarView(children: [
              // ---- reported ----
              body(() {
                if (reports.isEmpty) return EmptyState('No open reports'.tr, icon: Icons.flag_outlined);
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: reports.length,
                  itemBuilder: (_, i) {
                    final r = reports[i];
                    return AppCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.red.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
                            child: Text(r.targetType.tr.toUpperCase(), style: const TextStyle(color: AppColors.red, fontSize: 10, fontWeight: FontWeight.w800)),
                          ),
                          const Spacer(),
                          Text(timeAgo(r.createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                        ]),
                        const SizedBox(height: 8),
                        Text(r.targetTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(r.reason.tr, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                        if ((r.note ?? '').isNotEmpty) Text(r.note!, style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _act(() => repo.dismissReport(r.id), 'Report dismissed'.tr),
                              child: Text('Dismiss'.tr),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white),
                              onPressed: () => _act(() => repo.removeReported(r), 'Content removed'.tr),
                              child: Text('Remove content'.tr),
                            ),
                          ),
                        ]),
                      ]),
                    );
                  },
                );
              }),
              // ---- blocked ----
              body(() {
                if (blocked.isEmpty) return EmptyState('No blocked users'.tr, icon: Icons.lock_open);
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: blocked.length,
                  itemBuilder: (_, i) {
                    final p = blocked[i];
                    return AppCard(
                      child: Row(children: [
                        Avatar(name: p.fullName),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(p.email, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
                          ]),
                        ),
                        TextButton(onPressed: () => _act(() => repo.setBlocked(p.id, false), 'User unblocked'.tr), child: Text(ref.t('Unblock'))),
                      ]),
                    );
                  },
                );
              }),
              // ---- deleted log ----
              body(() {
                if (log.isEmpty) return EmptyState('Nothing has been removed yet'.tr, icon: Icons.delete_outline);
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: log.length,
                  itemBuilder: (_, i) => AppCard(
                    child: Row(children: [
                      const CircleAvatar(backgroundColor: Color(0x22E53935), child: Icon(Icons.delete_outline, color: AppColors.red)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(trNotification(log[i].title), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(fmtDateTime(log[i].createdAt), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                        ]),
                      ),
                    ]),
                  ),
                );
              }),
            ]),
          ),
        );
      },
    );
  }
}

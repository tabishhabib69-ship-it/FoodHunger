import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../admin/admin_home.dart';
import 'main_shell.dart';

/// Decides which UI to show after login: donor, receiver or admin.
class RoleGate extends ConsumerWidget {
  const RoleGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.orange))),
      error: (e, _) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(errText(e)),
            TextButton(onPressed: () => ref.invalidate(profileProvider), child: Text('Retry'.tr)),
            TextButton(onPressed: () => ref.read(repoProvider).signOut(), child: Text('Logout'.tr)),
          ]),
        ),
      ),
      data: (p) {
        if (p == null) {
          return Scaffold(
            body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Profile not found'.tr),
                TextButton(onPressed: () => ref.read(repoProvider).signOut(), child: Text('Logout'.tr)),
              ]),
            ),
          );
        }
        if (p.isAdmin) return const AdminHome();
        return MainShell(isDonor: p.isDonor);
      },
    );
  }
}

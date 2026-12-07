import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

/// Asks for a reason and stores a report ('post', 'comment', 'user', 'group', 'event').
Future<void> reportContent(
  BuildContext context,
  WidgetRef ref, {
  required String type,
  required String id,
  String? ownerId,
  required String title,
}) async {
  final repo = ref.read(repoProvider);
  final answer = await reportDialog(context);
  if (answer == null || !context.mounted) return;
  await runAction(
    context,
    () => repo.report(targetType: type, targetId: id, ownerId: ownerId, title: title, reason: answer.reason, note: answer.note),
    done: 'Reported. Thank you!'.tr,
  );
}

import 'package:intl/intl.dart';

import 'l10n.dart';

String fmtDate(DateTime d) => DateFormat('d MMM yyyy', currentLang).format(d);
String fmtTime(DateTime d) => DateFormat('h:mm a', currentLang).format(d);
String fmtDateTime(DateTime d) => '${fmtDate(d)} • ${fmtTime(d)}';

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now'.tr;
  if (diff.inMinutes < 60) return '{n} min ago'.trf({'n': diff.inMinutes});
  if (diff.inHours < 24) return '{n} h ago'.trf({'n': diff.inHours});
  if (diff.inDays < 7) return '{n} days ago'.trf({'n': diff.inDays});
  return fmtDate(d);
}

String fmtKm(double km) => '{n} km'.trf({'n': km < 10 ? km.toStringAsFixed(1) : km.round()});

String mmss(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${(s ~/ 60)}:${(s % 60).toString().padLeft(2, '0')}';
}

String statusLabel(String status) => switch (status) {
      'pending' => 'Pending'.tr,
      'in_progress' => 'In progress'.tr,
      'accepted' => 'Accepted'.tr,
      'received' => 'Received'.tr,
      'completed' => 'Completed'.tr,
      'expired' => 'Expired'.tr,
      'rejected' => 'Declined'.tr,
      'cancelled' => 'Cancelled'.tr,
      _ => status,
    };

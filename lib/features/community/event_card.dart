import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// Event cover card used on the receiver home, Events tab and My Events.
class EventCard extends StatelessWidget {
  const EventCard(this.e, {super.key, this.joined = false});
  final EventM e;
  final bool joined;

  (String, String) get _state {
    if (e.cancelled) return ('cancelled', 'Cancelled'.tr);
    if (e.isExpired) return ('expired', 'Expired'.tr);
    if (joined) return ('completed', '${'Joined'.tr} ✓');
    if (e.isFull) return ('rejected', 'Full'.tr);
    return ('pending', 'Open'.tr);
  }

  @override
  Widget build(BuildContext context) {
    const grey = TextStyle(color: AppColors.textGrey, fontSize: 12);
    final (status, label) = _state;
    return AppCard(
      padding: EdgeInsets.zero,
      margin: EdgeInsets.zero,
      onTap: () => context.push('/event/${e.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(aspectRatio: 16 / 9, child: NetImage(e.imageUrl, icon: Icons.event)),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
              const SizedBox(width: 8),
              StatusChip(status, label: label),
            ]),
            Text('by {name}'.trf({'name': e.organizerName}), maxLines: 1, overflow: TextOverflow.ellipsis, style: grey),
            Text(fmtDateTime(e.eventDate), style: const TextStyle(fontSize: 12)),
            Text(e.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: grey),
            if (e.capacity != null) Text('{n} of {max} places taken'.trf({'n': e.registered, 'max': e.capacity!}), style: grey),
          ]),
        ),
      ]),
    );
  }
}

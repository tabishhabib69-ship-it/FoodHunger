import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../shared/location_picker.dart';

/// After the donor accepts, the receiver confirms where they are starting from.
class ReceiverSpotScreen extends ConsumerWidget {
  const ReceiverSpotScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(profileProvider).valueOrNull;
    return AppPage(
      title: ref.t('Confirm your location'),
      maxWidth: 900,
      body: LocationPicker(
        key: ValueKey(me?.id),
        initial: (me != null && me.hasSpot) ? LatLng(me.lat!, me.lng!) : null,
        buttonLabel: ref.t('Confirm spot'),
        confirmedText: ' ',
        onConfirm: (pos, address) async {
          await ref.read(repoProvider).setReceiverLocation(requestId, pos.latitude, pos.longitude, address);
          if (context.mounted) context.pushReplacement('/live-tracking/$requestId');
        },
      ),
    );
  }
}

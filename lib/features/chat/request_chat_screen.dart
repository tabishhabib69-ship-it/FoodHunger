import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import 'chat_view.dart';

Future<bool> dialPhone(String phone) async {
  try {
    return await launchUrl(Uri(scheme: 'tel', path: phone));
  } catch (_) {
    return false;
  }
}

/// Chat between donor and receiver of one accepted request.
class RequestChatScreen extends ConsumerStatefulWidget {
  const RequestChatScreen({super.key, required this.requestId, this.offerCall = false});
  final String requestId;
  final bool offerCall;
  @override
  ConsumerState<RequestChatScreen> createState() => _RequestChatScreenState();
}

class _RequestChatScreenState extends ConsumerState<RequestChatScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.offerCall) WidgetsBinding.instance.addPostFrameCallback((_) => _call());
  }

  Future<void> _call() async {
    final contact = await ref.read(repoProvider).contact(widget.requestId).catchError((_) => null);
    if (!mounted) return;
    final phone = contact?.phone ?? '';
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.phone),
            title: Text('Phone call'.tr),
            subtitle: Text(phone.isEmpty ? 'No phone number saved'.tr : phone),
            enabled: phone.isNotEmpty,
            onTap: () => Navigator.pop(c, 'phone'),
          ),
          ListTile(
            leading: const Icon(Icons.headset_mic_outlined),
            title: Text('In-app call'.tr),
            onTap: () => Navigator.pop(c, 'app'),
          ),
        ]),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'app') {
      context.push('/call/${widget.requestId}');
    } else if (!await dialPhone(phone) && mounted) {
      toast(context, 'Could not open the dialer'.tr, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.requestId;
    final messages = ref.watch(requestMessagesProvider(id));
    final request = ref.watch(requestProvider(id));
    final contact = ref.watch(contactProvider(id)).valueOrNull;
    final repo = ref.read(repoProvider);
    ref.listen(requestMessagesProvider(id), (_, next) {
      if (next.valueOrNull?.any((m) => m.senderId != repo.uid && m.readAt == null) ?? false) {
        repo.markMessagesRead(id).ignore();
      }
    });
    final accepted = request.valueOrNull?.isAccepted ?? false;

    return AppPage(
      title: contact?.name ?? 'Chat'.tr,
      fallback: '/home',
      maxWidth: 800,
      orange: true,
      actions: [if (accepted) IconButton(tooltip: 'Call'.tr, onPressed: _call, icon: const Icon(Icons.call))],
      body: request.body((r) {
        if (r == null) return EmptyState('Request not found'.tr);
        return ChatView(
          messages: messages,
          mediaFolder: 'request/$id',
          showTicks: true,
          canSend: r.isAccepted,
          closedText: 'Chat is open only while a pickup is accepted'.tr,
          onSend: ({required kind, body, mediaPath, durationMs}) =>
              repo.sendRequestMessage(id, kind: kind, body: body, mediaPath: mediaPath, durationMs: durationMs),
        );
      }),
    );
  }
}

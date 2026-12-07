import 'dart:async';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/image_pick.dart';
import 'voice.dart';

typedef SendMessage = Future<void> Function({required String kind, String? body, String? mediaPath, int? durationMs});

/// Message list and composer shared by the request chat and group chats.
class ChatView extends ConsumerStatefulWidget {
  const ChatView({
    super.key,
    required this.messages,
    required this.mediaFolder,
    required this.onSend,
    this.canSend = true,
    this.closedText,
    this.showSenders = false,
    this.showTicks = false,
  });
  final AsyncValue<List<ChatMessage>> messages;
  final String mediaFolder; // "request/<id>" or "group/<id>"
  final SendMessage onSend;
  final bool canSend, showSenders, showTicks;
  final String? closedText;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _ctrl = TextEditingController();
  final _recorder = VoiceRecorder();
  bool _recording = false, _cancelling = false, _sending = false;
  int _seconds = 0;
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    _ctrl.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    final ok = await runAction(context, () => widget.onSend(kind: 'text', body: text));
    if (!ok && mounted) _ctrl.text = text;
  }

  Future<void> _sendMedia(String kind, Uint8List bytes, {required String ext, required String type, String? body, int? durationMs}) async {
    setState(() => _sending = true);
    await runAction(context, () async {
      final path = await ref.read(repoProvider).uploadChatMedia(widget.mediaFolder, bytes, ext: ext, contentType: type);
      await widget.onSend(kind: kind, body: body, mediaPath: path, durationMs: durationMs);
    });
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _photo() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text('Open camera'.tr),
              onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text('Choose from gallery'.tr),
              onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null || !mounted) return;
    final bytes = await pickImage(context, source);
    if (bytes != null && mounted) await _sendMedia('image', bytes, ext: 'jpg', type: 'image/jpeg');
  }

  Future<void> _startRecording() async {
    var ok = false;
    try {
      ok = await _recorder.start();
    } catch (_) {}
    if (!mounted) return;
    if (!ok) return toast(context, 'Microphone permission is needed to record'.tr, error: true);
    _seconds = 0;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
    setState(() {
      _recording = true;
      _cancelling = false;
    });
  }

  Future<void> _stopRecording() async {
    if (!_recorder.active) return;
    _tick?.cancel();
    final cancel = _cancelling;
    setState(() => _recording = false);
    final note = await _recorder.stop(cancel: cancel);
    if (note != null && mounted) {
      await _sendMedia('voice', note.bytes, ext: note.ext, type: note.contentType, body: note.waveform, durationMs: note.durationMs);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref.read(repoProvider).uid;
    return Column(children: [
      Expanded(
        child: widget.messages.body((list) {
          if (list.isEmpty) return EmptyState('No messages yet. Say hello! 👋'.tr, icon: Icons.chat_bubble_outline);
          // reversed list keeps the newest message in view, also with the keyboard open
          return ListView.builder(
            reverse: true,
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final m = list[list.length - 1 - i];
              return _Bubble(m, key: ValueKey(m.id), mine: m.senderId == myId, showSender: widget.showSenders, showTick: widget.showTicks);
            },
          );
        }),
      ),
      if (_sending) const LinearProgressIndicator(color: AppColors.orange),
      SafeArea(
        top: false,
        child: !widget.canSend
            ? Padding(
                padding: const EdgeInsets.all(14),
                child: Text(widget.closedText ?? '', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey)),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Row(children: [
                  if (!_recording)
                    IconButton(tooltip: 'Send photo'.tr, onPressed: _photo, icon: const Icon(Icons.photo_camera_outlined, color: AppColors.orange)),
                  Expanded(
                    child: _recording
                        ? Row(children: [
                            const Icon(Icons.fiber_manual_record, color: AppColors.red),
                            const SizedBox(width: 6),
                            Text(mmss(Duration(seconds: _seconds))),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                (_cancelling ? 'Release to cancel' : 'Slide to cancel').tr,
                                style: TextStyle(color: _cancelling ? AppColors.red : AppColors.textGrey),
                              ),
                            ),
                          ])
                        : TextField(
                            controller: _ctrl,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendText(),
                            decoration: InputDecoration(hintText: 'Type a message…'.tr),
                          ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => toast(context, 'Hold to record, release to send'.tr),
                    onLongPressStart: (_) => _startRecording(),
                    onLongPressMoveUpdate: (d) {
                      final rtl = Directionality.of(context) == TextDirection.rtl;
                      final dx = d.offsetFromOrigin.dx;
                      final cancel = rtl ? dx > 70 : dx < -70;
                      if (cancel != _cancelling) setState(() => _cancelling = cancel);
                    },
                    onLongPressEnd: (_) => _stopRecording(),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(Icons.mic, size: _recording ? 34 : 26, color: _recording ? AppColors.red : AppColors.orange),
                    ),
                  ),
                  if (!_recording)
                    IconButton.filled(
                      tooltip: 'Send'.tr,
                      style: IconButton.styleFrom(backgroundColor: AppColors.orange),
                      onPressed: _sendText,
                      icon: const Icon(Icons.send),
                    ),
                ]),
              ),
      ),
    ]);
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble(this.m, {super.key, required this.mine, required this.showSender, required this.showTick});
  final ChatMessage m;
  final bool mine, showSender, showTick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (m.kind == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          (m.body == 'left' ? '{name} left the group' : '{name} joined the group').trf({'name': m.senderName}),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
        ),
      );
    }
    final fg = mine ? Colors.white : AppColors.textDark;
    final path = m.mediaPath;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: (MediaQuery.sizeOf(context).width * .78).clamp(0, 420)),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: mine ? AppColors.orange : Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (showSender && !mine)
            Text(m.senderName, style: const TextStyle(color: AppColors.deepOrange, fontSize: 11, fontWeight: FontWeight.w700)),
          if (m.kind == 'voice' && path != null)
            VoiceBubble(url: () => ref.read(repoProvider).signedUrl(path), durationMs: m.durationMs ?? 0, waveform: m.body, color: fg)
          else if (m.kind == 'image' && path != null)
            FutureBuilder<String>(
              future: ref.read(repoProvider).signedUrl(path),
              builder: (_, snap) => GestureDetector(
                onTap: snap.data == null ? null : () => _fullScreen(context, snap.data!),
                child: NetImage(snap.data, width: 200, height: 200, radius: 10, icon: Icons.image_outlined),
              ),
            )
          else
            Text(m.body, style: TextStyle(color: fg)),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(fmtTime(m.createdAt), style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : AppColors.textGrey)),
            if (mine && showTick) ...[
              const SizedBox(width: 4),
              Icon(m.readAt == null ? Icons.done : Icons.done_all, size: 14, color: m.readAt == null ? Colors.white70 : const Color(0xFF0D47A1)),
            ],
          ]),
        ]),
      ),
    );
  }

  void _fullScreen(BuildContext context, String url) => showDialog<void>(
        context: context,
        builder: (c) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(children: [
            Positioned.fill(child: InteractiveViewer(child: Image.network(url, fit: BoxFit.contain))),
            SafeArea(child: IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close, color: Colors.white))),
          ]),
        ),
      );
}

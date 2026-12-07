import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import 'request_chat_screen.dart';

enum CallMode { outgoing, answer, decline }

enum _Phase { connecting, ringing, talking, ended, failed }

/// Voice call over WebRTC. Offer/answer/ICE travel on a private Supabase
/// Realtime broadcast channel that only the two participants may use.
class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key, required this.requestId, this.mode = CallMode.outgoing});
  final String requestId;
  final CallMode mode;
  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  late final Repo _repo = ref.read(repoProvider);
  RealtimeChannel? _channel;
  RTCPeerConnection? _pc;
  MediaStream? _local;
  final _remote = RTCVideoRenderer();
  bool _rendererReady = false;

  final _pendingIce = <RTCIceCandidate>[];
  bool _remoteSet = false, _offered = false, _muted = false, _speaker = false;
  _Phase _phase = _Phase.connecting;
  String? _error;
  String _phone = '';
  Timer? _timeout, _clock;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    _repo.contact(widget.requestId).then((c) => _phone = c?.phone ?? '').ignore();
    try {
      if (widget.mode == CallMode.decline) {
        await _subscribe();
        await _signal('decline');
        return _finish(close: true);
      }
      await _remote.initialize();
      _rendererReady = true;
      _local = await navigator.mediaDevices.getUserMedia({'audio': true, 'video': false});
      final pc = _pc = await createPeerConnection({'iceServers': AppConfig.iceServers});
      for (final t in _local!.getAudioTracks()) {
        await pc.addTrack(t, _local!);
      }
      pc.onIceCandidate = (c) => _signal('ice', {'candidate': c.candidate, 'mid': c.sdpMid, 'line': c.sdpMLineIndex});
      pc.onTrack = (e) {
        if (e.streams.isNotEmpty && mounted) setState(() => _remote.srcObject = e.streams.first);
      };
      pc.onConnectionState = (s) {
        if (s == RTCPeerConnectionState.RTCPeerConnectionStateConnected) _connected();
        if (s == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          _fail('The call could not connect on this network');
        }
      };
      await _subscribe();
      if (widget.mode == CallMode.answer) {
        await _signal('ready');
      } else {
        await _repo.ringCall(widget.requestId);
        if (mounted) setState(() => _phase = _Phase.ringing);
      }
      _timeout = Timer(const Duration(seconds: 35), () => _fail('No answer'));
    } catch (e) {
      _fail(errText(e));
    }
  }

  Future<void> _subscribe() {
    final done = Completer<void>();
    final channel = _channel = _repo.callChannel(widget.requestId);
    channel.onBroadcast(event: 'signal', callback: (p) => _onSignal(p)).subscribe((status, error) {
      if (done.isCompleted) return;
      if (status == RealtimeSubscribeStatus.subscribed) {
        done.complete();
      } else if (status == RealtimeSubscribeStatus.channelError || status == RealtimeSubscribeStatus.timedOut) {
        done.completeError(Exception('Could not reach the call server'));
      }
    });
    return done.future.timeout(const Duration(seconds: 10));
  }

  Future<void> _signal(String kind, [Map<String, dynamic> data = const {}]) async =>
      _channel?.sendBroadcastMessage(event: 'signal', payload: {'kind': kind, ...data});

  Future<void> _onSignal(Map<String, dynamic> raw) async {
    final m = raw['payload'] is Map ? Map<String, dynamic>.from(raw['payload'] as Map) : raw;
    final pc = _pc;
    try {
      switch (m['kind']) {
        case 'ready' when widget.mode == CallMode.outgoing && !_offered:
          _offered = true;
          final offer = await pc!.createOffer();
          await pc.setLocalDescription(offer);
          await _signal('offer', {'sdp': offer.sdp});
        case 'offer' when widget.mode == CallMode.answer:
          await pc!.setRemoteDescription(RTCSessionDescription(m['sdp'] as String, 'offer'));
          await _flushIce();
          final answer = await pc.createAnswer();
          await pc.setLocalDescription(answer);
          await _signal('answer', {'sdp': answer.sdp});
        case 'answer' when widget.mode == CallMode.outgoing:
          await pc!.setRemoteDescription(RTCSessionDescription(m['sdp'] as String, 'answer'));
          await _flushIce();
        case 'ice':
          final c = RTCIceCandidate(m['candidate'] as String?, m['mid'] as String?, (m['line'] as num?)?.toInt());
          _remoteSet ? await pc?.addCandidate(c) : _pendingIce.add(c);
        case 'decline':
          _fail('Call declined');
        case 'bye':
          _finish();
      }
    } catch (e) {
      _fail(errText(e));
    }
  }

  Future<void> _flushIce() async {
    _remoteSet = true;
    for (final c in _pendingIce) {
      await _pc?.addCandidate(c);
    }
    _pendingIce.clear();
  }

  void _connected() {
    if (!mounted || _phase == _Phase.talking) return;
    _timeout?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
    setState(() => _phase = _Phase.talking);
  }

  /// Shows why and, for the caller, falls back to the phone dialer.
  void _fail(String reason) {
    if (!mounted || _phase == _Phase.ended || _phase == _Phase.failed) return;
    _release();
    setState(() {
      _phase = _Phase.failed;
      _error = reason;
    });
    if (widget.mode == CallMode.outgoing && _phone.isNotEmpty) dialPhone(_phone);
  }

  void _finish({bool close = false}) {
    if (!mounted) return;
    _release();
    setState(() => _phase = _Phase.ended);
    if (close || widget.mode != CallMode.decline) goBack(context, '/chat/${widget.requestId}');
  }

  void _release() {
    _timeout?.cancel();
    _clock?.cancel();
    _local?.getTracks().forEach((t) => t.stop());
    _local?.dispose();
    _local = null;
    _pc?.close();
    _pc = null;
    final channel = _channel;
    _channel = null;
    if (channel != null) Future.delayed(const Duration(milliseconds: 500), () => _repo.db.removeChannel(channel));
  }

  @override
  void dispose() {
    if (_channel != null) _signal('bye').ignore();
    _release();
    if (_rendererReady) {
      _remote.srcObject = null;
      _remote.dispose();
    }
    super.dispose();
  }

  void _toggleMute() {
    _muted = !_muted;
    for (final t in _local?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !_muted;
    }
    setState(() {});
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _speaker = !_speaker);
    await Helper.setSpeakerphoneOn(_speaker);
  }

  @override
  Widget build(BuildContext context) {
    final contact = ref.watch(contactProvider(widget.requestId)).valueOrNull;
    final live = _phase != _Phase.failed && _phase != _Phase.ended;
    final status = switch (_phase) {
      _Phase.connecting => 'Connecting…'.tr,
      _Phase.ringing => 'Ringing…'.tr,
      _Phase.talking => mmss(Duration(seconds: _seconds)),
      _Phase.ended => 'Call ended'.tr,
      _Phase.failed => (_error ?? 'Call failed').tr,
    };

    Widget round(IconData icon, String tip, VoidCallback onTap, {Color? color, bool on = false}) => IconButton.filled(
          tooltip: tip,
          iconSize: 30,
          padding: const EdgeInsets.all(18),
          style: IconButton.styleFrom(
            backgroundColor: color ?? (on ? AppColors.orange : Colors.grey.shade300),
            foregroundColor: color != null || on ? Colors.white : AppColors.textDark,
          ),
          onPressed: onTap,
          icon: Icon(icon),
        );

    return AppPage(
      title: ref.t('In-app call'),
      fallback: '/chat/${widget.requestId}',
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // needed on web so the remote audio element exists
            if (_rendererReady) SizedBox(width: 1, height: 1, child: RTCVideoView(_remote)),
            Avatar(url: contact?.avatarUrl, name: contact?.name ?? '', radius: 52),
            const SizedBox(height: 12),
            Text(contact?.name ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(status, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey)),
            const SizedBox(height: 40),
            if (live)
              Wrap(spacing: 24, runSpacing: 12, alignment: WrapAlignment.center, children: [
                round(_muted ? Icons.mic_off : Icons.mic, 'Mute'.tr, _toggleMute, on: _muted),
                if (!kIsWeb) round(Icons.volume_up, 'Speaker'.tr, _toggleSpeaker, on: _speaker),
                round(Icons.call_end, 'Hang up'.tr, () {
                  _signal('bye').ignore();
                  _finish(close: true);
                }, color: AppColors.red),
              ])
            else ...[
              if (contact?.phone?.isNotEmpty ?? false)
                PrimaryButton(label: 'Call with phone'.tr, icon: Icons.phone, onPressed: () => dialPhone(contact!.phone!)),
              TextButton(onPressed: () => goBack(context, '/chat/${widget.requestId}'), child: Text('Close'.tr)),
            ],
          ]),
        ),
      ),
    );
  }
}

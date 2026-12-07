import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';

typedef VoiceNote = ({Uint8List bytes, int durationMs, String waveform, String ext, String contentType});

/// Records one voice note and keeps loudness samples for the waveform.
class VoiceRecorder {
  AudioRecorder? _recorder;
  StreamSubscription<Amplitude>? _amp;
  final _samples = <int>[];
  DateTime? _started;

  bool get active => _started != null;

  Future<bool> start() async {
    final rec = _recorder ??= AudioRecorder();
    if (!await rec.hasPermission()) return false;
    _samples.clear();
    final path = kIsWeb ? '' : '${(await getTemporaryDirectory()).path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await rec.start(const RecordConfig(encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc), path: path);
    _started = DateTime.now();
    _amp = rec.onAmplitudeChanged(const Duration(milliseconds: 120)).listen((a) {
      // -50 dB .. 0 dB becomes 5 .. 100
      final v = a.current.isFinite ? ((a.current + 50) * 2).round().clamp(5, 100) : 5;
      _samples.add(v);
    });
    return true;
  }

  /// Returns null when cancelled or too short.
  Future<VoiceNote?> stop({bool cancel = false}) async {
    final started = _started;
    if (started == null) return null;
    _started = null;
    await _amp?.cancel();
    final ms = DateTime.now().difference(started).inMilliseconds;
    if (cancel || ms < 800) {
      await _recorder?.cancel();
      return null;
    }
    final path = await _recorder?.stop();
    if (path == null) return null;
    return (
      bytes: await XFile(path).readAsBytes(),
      durationMs: ms,
      waveform: _compress(_samples).join(','),
      ext: kIsWeb ? 'webm' : 'm4a',
      contentType: kIsWeb ? 'audio/webm' : 'audio/mp4',
    );
  }

  void dispose() {
    _amp?.cancel();
    _recorder?.dispose();
  }

  static List<int> _compress(List<int> s, [int bars = 32]) {
    if (s.length <= bars) return s;
    return [for (var i = 0; i < bars; i++) s.sublist(i * s.length ~/ bars, (i + 1) * s.length ~/ bars).reduce(max)];
  }
}

/// Play button, waveform with progress, and duration.
class VoiceBubble extends StatefulWidget {
  const VoiceBubble({super.key, required this.url, required this.durationMs, required this.waveform, required this.color});
  final Future<String> Function() url;
  final int durationMs;
  final String waveform;
  final Color color;

  @override
  State<VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<VoiceBubble> {
  AudioPlayer? _player;
  final _subs = <StreamSubscription<dynamic>>[];
  Duration _position = Duration.zero;
  bool _playing = false;

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player!.pause();
        setState(() => _playing = false);
        return;
      }
      if (_player == null) {
        final p = _player = AudioPlayer();
        _subs.add(p.onPositionChanged.listen((d) {
          if (mounted) setState(() => _position = d);
        }));
        _subs.add(p.onPlayerComplete.listen((_) {
          if (mounted) {
            setState(() {
              _playing = false;
              _position = Duration.zero;
            });
          }
        }));
      }
      if (_position == Duration.zero) {
        await _player!.play(UrlSource(await widget.url()));
      } else {
        await _player!.resume();
      }
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      if (mounted) toast(context, 'This voice note cannot be played on this device'.tr, error: true);
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var bars = widget.waveform.split(',').map(int.tryParse).whereType<int>().toList();
    if (bars.isEmpty) bars = List.filled(24, 20);
    final progress = widget.durationMs == 0 ? 0.0 : _position.inMilliseconds / widget.durationMs;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: (_playing ? 'Pause' : 'Play').tr,
          onPressed: _toggle,
          icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle, color: widget.color, size: 34),
        ),
        Flexible(
          child: SizedBox(
            height: 28,
            width: 120,
            child: Row(children: [
              for (var i = 0; i < bars.length; i++)
                Expanded(
                  child: Center(
                    child: Container(
                      width: 2.5,
                      height: 4 + bars[i] * .24,
                      color: widget.color.withValues(alpha: i / bars.length < progress ? 1 : .45),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        Text(mmss(_playing || _position > Duration.zero ? _position : Duration(milliseconds: widget.durationMs)),
            style: TextStyle(color: widget.color, fontSize: 11)),
      ]),
    );
  }
}

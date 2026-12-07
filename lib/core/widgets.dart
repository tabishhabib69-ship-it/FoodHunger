import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'constants.dart';
import 'utils.dart';

void toast(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.red : AppColors.green,
      behavior: SnackBarBehavior.floating,
    ));
}

String errText(Object e) {
  if (e is AuthException) return e.message;
  if (e is PostgrestException) return e.message;
  return e.toString().replaceFirst('Exception: ', '');
}

AppBar orangeAppBar(String title, {List<Widget>? actions, PreferredSizeWidget? bottom}) => AppBar(
      title: Text(title),
      backgroundColor: AppColors.orange,
      foregroundColor: Colors.white,
      titleTextStyle: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
      actions: actions,
      bottom: bottom,
    );

extension AsyncBody<T> on AsyncValue<T> {
  Widget body(Widget Function(T data) builder) => when(
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
        error: (e, _) => Center(
          child: Padding(padding: const EdgeInsets.all(24), child: Text(errText(e), textAlign: TextAlign.center)),
        ),
      );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.color,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? AppColors.orange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade300,
          disabledForegroundColor: Colors.grey.shade600,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
            : Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Flexible(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              ]),
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.color, this.onTap, this.margin});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(.6)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;

  static Color colorOf(String s) {
    switch (s) {
      case 'received':
      case 'completed':
        return AppColors.green;
      case 'in_progress':
        return AppColors.purple;
      case 'accepted':
        return AppColors.blue;
      case 'expired':
      case 'rejected':
      case 'cancelled':
        return AppColors.red;
      default:
        return AppColors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = colorOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
      child: Text(status, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, this.url, required this.name, this.radius = 20});
  final String? url;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final has = url != null && url!.isNotEmpty;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.orange.withOpacity(.2),
      backgroundImage: has ? NetworkImage(url!) : null,
      child: has
          ? null
          : Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              style: TextStyle(color: AppColors.deepOrange, fontWeight: FontWeight.bold, fontSize: radius * .8)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: AppColors.orange.withOpacity(.5)),
            const SizedBox(height: 10),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey)),
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Row(children: [
          Container(width: 4, height: 20, color: AppColors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ]),
      );
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.icon, this.label, this.value, {super.key});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Icon(icon, size: 20, color: AppColors.orange),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: AppColors.textGrey)),
          const Spacer(),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}

/// Text field with an optional microphone button (speech-to-text).
class VoiceTextField extends StatefulWidget {
  const VoiceTextField({
    super.key,
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.voice = true,
    this.validator,
    this.keyboardType,
    this.onSubmitted,
    this.obscure = false,
  });
  final TextEditingController controller;
  final String label;
  final int maxLines;
  final bool voice;
  final bool obscure;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;

  @override
  State<VoiceTextField> createState() => _VoiceTextFieldState();
}

class _VoiceTextFieldState extends State<VoiceTextField> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _listening = false;

  Future<void> _toggle() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final ok = await _speech.initialize();
    if (!ok) {
      if (mounted) toast(context, 'Microphone / speech recognition not available', error: true);
      return;
    }
    if (mounted) setState(() => _listening = true);
    await _speech.listen(onResult: (r) {
      widget.controller.text = r.recognizedWords;
      widget.controller.selection = TextSelection.collapsed(offset: widget.controller.text.length);
      if (r.finalResult && mounted) setState(() => _listening = false);
    });
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      maxLines: widget.maxLines,
      validator: widget.validator,
      keyboardType: widget.keyboardType,
      obscureText: widget.obscure,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: widget.voice
            ? IconButton(
                onPressed: _toggle,
                icon: CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.orange,
                  child: Icon(_listening ? Icons.mic : Icons.mic_none, size: 16, color: Colors.white),
                ),
              )
            : null,
      ),
    );
  }
}

/// Circular countdown used for the 2-minute request timer.
class CountdownRing extends StatefulWidget {
  const CountdownRing({super.key, required this.expiresAt, required this.totalSeconds, this.size = 160, this.onExpire});
  final DateTime expiresAt;
  final int totalSeconds;
  final double size;
  final VoidCallback? onExpire;

  @override
  State<CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<CountdownRing> {
  Timer? _timer;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!_fired && widget.expiresAt.difference(DateTime.now()).inSeconds <= 0) {
        _fired = true;
        widget.onExpire?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.expiresAt.difference(DateTime.now());
    final frac = (remaining.inSeconds / widget.totalSeconds).clamp(0.0, 1.0);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: frac,
            strokeWidth: 12,
            backgroundColor: AppColors.orange.withOpacity(.2),
            color: AppColors.orange,
          ),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text(mmss(remaining), style: TextStyle(fontSize: widget.size / 4.5, fontWeight: FontWeight.w700, color: AppColors.orange)),
          const Text('time left', style: TextStyle(color: AppColors.textGrey, fontSize: 12)),
        ]),
      ]),
    );
  }
}

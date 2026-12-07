import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'constants.dart';
import 'l10n.dart';
import 'responsive.dart';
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

/// Error codes raised by the database functions.
const _dbErrors = {
  'FOOD_UNAVAILABLE': 'Someone else has already requested this food.',
  'OUT_OF_RANGE': 'This food is more than 10 km away.',
  'LOCATION_REQUIRED': 'Please pin your Hungerspot first.',
  'PICKUP_LOCATION_REQUIRED': 'Please pin your Hungerspot first.',
  'ONLY_RECEIVERS': 'Only receivers can request food.',
  'REQUEST_CLOSED': 'This request is no longer available.',
  'DONATION_CLOSED': 'This donation can no longer be changed.',
  'REASON_REQUIRED': 'Please give a reason.',
  'COOKED_IN_FUTURE': 'Cooked time cannot be in the future',
  'COOKED_TOO_OLD': 'Food cooked more than 24 hours ago cannot be donated',
  'EXPIRY_BEFORE_COOKED': 'Expiry time must be after cooked time',
  'WRONG_AUDIENCE': 'This group is not open to your account type.',
  'OUTSIDE_AREA': 'You are outside the area of this group.',
  'ALREADY_MEMBER': 'This person is already a member.',
  'OWNER_CANNOT_LEAVE': 'The owner cannot leave. Delete the group instead.',
  'EVENT_FULL': 'This event is full.',
  'EVENT_CLOSED': 'Registration is closed for this event.',
  'NOT_ALLOWED': 'You are not allowed to do this.',
};

String errText(Object e) {
  final raw = switch (e) {
    AuthException a => a.message,
    PostgrestException p => p.message,
    _ => e.toString().replaceFirst('Exception: ', ''),
  };
  for (final entry in _dbErrors.entries) {
    if (raw.contains(entry.key)) return entry.value.tr;
  }
  return raw.tr;
}

/// Runs an action and shows the error, if any. Returns true on success.
Future<bool> runAction(BuildContext context, Future<void> Function() action, {String? done}) async {
  try {
    await action();
    if (done != null && context.mounted) toast(context, done);
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errText(e), error: true);
    return false;
  }
}

Future<bool> confirmDialog(BuildContext context, String title, {String? message, String confirm = 'Yes'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text('Cancel'.tr)),
          TextButton(onPressed: () => Navigator.pop(d, true), child: Text(confirm.tr, style: const TextStyle(color: AppColors.red))),
        ],
      ),
    ) ??
    false;

/// One text field in a dialog. Returns null when dismissed.
Future<String?> textDialog(BuildContext context, String title, {String initial = '', bool required = false, int lines = 3}) =>
    showDialog<String>(context: context, builder: (_) => _TextDialog(title, initial, required, lines));

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.title, this.initial, this.isRequired, this.lines);
  final String title, initial;
  final bool isRequired;
  final int lines;
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _c = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(controller: _c, maxLines: widget.lines, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel'.tr)),
          TextButton(
            onPressed: () {
              if (widget.isRequired && _c.text.trim().isEmpty) return;
              Navigator.pop(context, _c.text.trim());
            },
            child: Text('OK'.tr),
          ),
        ],
      );
}

/// Reason list plus optional note.
Future<({String reason, String note})?> reportDialog(BuildContext context) {
  var reason = reportReasons.first;
  final note = TextEditingController();
  return showDialog<({String reason, String note})>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) => AlertDialog(
        title: Text('Report'.tr),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                isExpanded: true,
                items: [for (final r in reportReasons) DropdownMenuItem(value: r, child: Text(r.tr, overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setS(() => reason = v ?? reason),
              ),
              const SizedBox(height: 10),
              TextField(controller: note, maxLines: 2, decoration: InputDecoration(hintText: 'Note (optional)'.tr)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text('Cancel'.tr)),
          TextButton(onPressed: () => Navigator.pop(d, (reason: reason, note: note.text.trim())), child: Text('Report'.tr)),
        ],
      ),
    ),
  );
}

/// Back button that still works after a page refresh or a deep link.
void goBack(BuildContext context, [String fallback = '/home']) =>
    context.canPop() ? context.pop() : context.go(fallback);

/// Standard pushed screen: app bar with a working back button and centred content.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.body,
    this.fallback = '/home',
    this.orange = false,
    this.actions,
    this.maxWidth = Responsive.formWidth,
    this.titleWidget,
  });
  final String title;
  final Widget body;
  final String fallback;
  final bool orange;
  final List<Widget>? actions;
  final double maxWidth;
  final Widget? titleWidget;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => goBack(context, fallback)),
          title: titleWidget ?? Text(title),
          backgroundColor: orange ? AppColors.orange : null,
          foregroundColor: orange ? Colors.white : null,
          titleTextStyle: orange ? const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600) : null,
          actions: actions,
        ),
        body: SafeArea(child: ContentBox(maxWidth: maxWidth, child: body)),
      );
}

AppBar orangeAppBar(String title, {List<Widget>? actions, PreferredSizeWidget? bottom, Widget? leading}) => AppBar(
      leading: leading,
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
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.loading = false, this.color, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                Flexible(
                    child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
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
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: .6)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.label});
  final String status;
  final String? label;

  static Color colorOf(String s) => switch (s) {
        'received' || 'completed' => AppColors.green,
        'in_progress' => AppColors.purple,
        'accepted' => AppColors.blue,
        'expired' || 'rejected' || 'cancelled' => AppColors.red,
        _ => AppColors.orange,
      };

  @override
  Widget build(BuildContext context) {
    final c = colorOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: .14), borderRadius: BorderRadius.circular(20)),
      child: Text(label ?? statusLabel(status), style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

/// Cached network image with a placeholder and a clean fallback icon.
class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.width, this.height, this.icon = Icons.restaurant, this.radius = 0});
  final String? url;
  final double? width, height;
  final IconData icon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    Widget box(Widget child) => Container(
        width: width, height: height, color: AppColors.orange.withValues(alpha: .14), alignment: Alignment.center, child: child);
    final fallback = box(Icon(icon, color: AppColors.orange, size: 32));
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (url == null || url!.isEmpty)
          ? fallback
          : CachedNetworkImage(
              imageUrl: url!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              placeholder: (_, __) => box(const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
              errorWidget: (_, __, ___) => fallback,
            ),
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
      backgroundColor: AppColors.orange.withValues(alpha: .2),
      backgroundImage: has ? CachedNetworkImageProvider(url!) : null,
      child: has
          ? null
          : Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              textScaler: TextScaler.noScaling,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: AppColors.orange.withValues(alpha: .5)),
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
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: AppColors.orange),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: Text(label, style: const TextStyle(color: AppColors.textGrey))),
          const SizedBox(width: 8),
          Expanded(flex: 3, child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}

/// Text field with an optional microphone button (speech-to-text).
class VoiceTextField extends StatefulWidget {
  const VoiceTextField({super.key, required this.controller, required this.label, this.maxLines = 1, this.validator, this.onSubmitted});
  final TextEditingController controller;
  final String label;
  final int maxLines;
  final String? Function(String?)? validator;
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
      if (mounted) toast(context, 'Microphone / speech recognition not available'.tr, error: true);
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
    if (_listening) _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      maxLines: widget.maxLines,
      validator: widget.validator,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: IconButton(
          onPressed: _toggle,
          icon: CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.orange,
            child: Icon(_listening ? Icons.mic : Icons.mic_none, size: 16, color: Colors.white),
          ),
        ),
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
            backgroundColor: AppColors.orange.withValues(alpha: .2),
            color: AppColors.orange,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: FittedBox(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(mmss(remaining), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: AppColors.orange)),
              Text('time left'.tr, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
            ]),
          ),
        ),
      ]),
    );
  }
}

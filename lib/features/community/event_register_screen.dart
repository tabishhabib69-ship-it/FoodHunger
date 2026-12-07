import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class EventRegisterScreen extends ConsumerWidget {
  const EventRegisterScreen({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(profileProvider);
    return AppPage(
      title: ref.t('Registration'),
      fallback: '/event/$eventId',
      orange: true,
      body: me.body((p) => p == null ? EmptyState('Profile not found'.tr) : _Form(eventId, p, key: ValueKey(p.id))),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.eventId, this.me, {super.key});
  final String eventId;
  final Profile me;
  @override
  ConsumerState<_Form> createState() => _FormState2();
}

class _FormState2 extends ConsumerState<_Form> {
  late final _name = TextEditingController(text: widget.me.fullName);
  late final _phone = TextEditingController(text: widget.me.phone);
  late final _email = TextEditingController(text: widget.me.email);
  bool _agree = false, _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if ([_name, _phone, _email].any((c) => c.text.trim().isEmpty)) {
      return toast(context, 'Please fill in all the fields'.tr, error: true);
    }
    if (!_agree) return toast(context, 'Please accept the terms & conditions'.tr, error: true);
    setState(() => _loading = true);
    final ok = await runAction(
      context,
      () => ref.read(repoProvider).registerForEvent(widget.eventId, _name.text.trim(), _phone.text.trim(), _email.text.trim()),
      done: 'You are registered!'.tr,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) goBack(context, '/event/${widget.eventId}');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(langProvider);
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextField(controller: _name, decoration: InputDecoration(labelText: 'Full name'.tr, prefixIcon: const Icon(Icons.badge_outlined))),
      const SizedBox(height: 12),
      TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: 'Phone'.tr, prefixIcon: const Icon(Icons.phone_outlined))),
      const SizedBox(height: 12),
      TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: 'Email'.tr, prefixIcon: const Icon(Icons.email_outlined))),
      CheckboxListTile(
        value: _agree,
        activeColor: AppColors.orange,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text('I agree to the terms & conditions'.tr, style: const TextStyle(fontSize: 13)),
        onChanged: (v) => setState(() => _agree = v ?? false),
      ),
      const SizedBox(height: 10),
      PrimaryButton(label: 'Register'.tr, loading: _loading, onPressed: _submit),
    ]);
  }
}

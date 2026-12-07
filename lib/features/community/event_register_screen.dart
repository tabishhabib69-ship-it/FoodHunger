import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class EventRegisterScreen extends ConsumerStatefulWidget {
  const EventRegisterScreen({super.key, required this.eventId});
  final String eventId;
  @override
  ConsumerState<EventRegisterScreen> createState() => _EventRegisterScreenState();
}

class _EventRegisterScreenState extends ConsumerState<EventRegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  bool _agree = false, _loading = false, _filled = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_agree) {
      toast(context, 'Please accept the terms & conditions', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(repoProvider).registerForEvent(widget.eventId, _name.text.trim(), _phone.text.trim(), _email.text.trim());
      if (mounted) {
        toast(context, 'You are registered!');
        context.pop();
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(profileProvider).valueOrNull;
    if (!_filled && me != null) {
      _name.text = me.fullName;
      _phone.text = me.phone;
      _email.text = me.email;
      _filled = true;
    }
    return Scaffold(
      appBar: orangeAppBar('Registration'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(children: [
            AppCard(
              color: AppColors.orange.withOpacity(.1),
              child: const Row(children: [
                Icon(Icons.event_available, color: AppColors.orange),
                SizedBox(width: 10),
                Expanded(child: Text('Complete registration to join the event', style: TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.person_outline, color: AppColors.orange),
                  SizedBox(width: 6),
                  Text('Personal Info', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 14),
                TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.badge_outlined)), validator: _req),
                const SizedBox(height: 12),
                TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined)), validator: _req),
                const SizedBox(height: 12),
                TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)), validator: _req),
              ]),
            ),
            CheckboxListTile(
              value: _agree,
              activeColor: AppColors.orange,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I agree to the terms & conditions', style: TextStyle(fontSize: 13)),
              onChanged: (v) => setState(() => _agree = v ?? false),
            ),
            const SizedBox(height: 10),
            PrimaryButton(label: 'Register', loading: _loading, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}

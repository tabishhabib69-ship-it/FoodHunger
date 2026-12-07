import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();
  String _role = 'donor';
  String _userType = userTypes.first;
  bool _loading = false;

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(repoProvider).signUp(
        email: _email.text.trim(),
        password: _password.text,
        meta: {
          'full_name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'address': _address.text.trim(),
          'role': _role,
          'user_type': _userType,
        },
      );
      if (!mounted) return;
      if (ref.read(supabaseProvider).auth.currentSession == null) {
        toast(context, 'Account created. Please verify your email, then log in.'.tr);
        context.go('/login');
      } else {
        toast(context, 'Welcome to RESERVE!'.tr);
        context.go('/home');
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required'.tr : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/login'))),
      body: SafeArea(
        child: ContentBox(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Create account'.tr, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Join RESERVE and help reduce food waste.'.tr, style: TextStyle(color: AppColors.textGrey)),
              const SizedBox(height: 22),
              Text('I want to'.tr, style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _roleBtn('donor', 'Donate food'.tr, Icons.volunteer_activism)),
                const SizedBox(width: 10),
                Expanded(child: _roleBtn('receiver', 'Receive food'.tr, Icons.restaurant)),
              ]),
              const SizedBox(height: 16),
              TextFormField(controller: _name, decoration: InputDecoration(labelText: 'Full name'.tr), validator: _req),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: ref.t('Email')),
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email'.tr : null,
              ),
              const SizedBox(height: 12),
              TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'Phone number'.tr), validator: _req),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _userType,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'You are a'.tr),
                items: userTypes.map((e) => DropdownMenuItem(value: e, child: Text(e.tr))).toList(),
                onChanged: (v) => setState(() => _userType = v ?? _userType),
              ),
              const SizedBox(height: 12),
              TextFormField(controller: _address, decoration: InputDecoration(labelText: 'Address'.tr), validator: _req),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(labelText: ref.t('Password')),
                validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters'.tr : null,
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: ref.t('Register'), loading: _loading, onPressed: _register),
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: () => context.go('/login'),
                  child: Text('Already have an account? Login'.tr, style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ),
        )),
      ),
    );
  }

  Widget _roleBtn(String value, String label, IconData icon) {
    final sel = _role == value;
    return InkWell(
      onTap: () => setState(() => _role = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: sel ? AppColors.orange : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange),
        ),
        child: Column(children: [
          Icon(icon, color: sel ? Colors.white : AppColors.orange),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: sel ? Colors.white : AppColors.orange, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

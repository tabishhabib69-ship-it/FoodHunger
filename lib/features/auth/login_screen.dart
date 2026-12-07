import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true, _remember = false, _loading = false;

  @override
  void initState() {
    super.initState();
    _loadRemembered();
  }

  Future<void> _loadRemembered() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('remembered_email');
    if (saved != null && mounted) {
      setState(() {
        _email.text = saved;
        _remember = true;
      });
    }
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_remember) {
        await prefs.setString('remembered_email', _email.text.trim());
      } else {
        await prefs.remove('remembered_email');
      }
      await ref.read(repoProvider).signIn(_email.text.trim(), _password.text);
      if (mounted) {
        toast(context, 'Login successful. You\'re all set to make a difference!');
        context.go('/home');
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      toast(context, 'Enter your email first', error: true);
      return;
    }
    try {
      await ref.read(repoProvider).resetPassword(email);
      if (mounted) toast(context, 'Password reset email sent');
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(langProvider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/onboarding')),
        actions: [
          TextButton(
            onPressed: () => ref.read(langProvider.notifier).state = lang == 'en' ? 'ur' : 'en',
            child: Text(lang == 'en' ? 'اردو' : 'English'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 12),
              Text.rich(
                const TextSpan(children: [
                  TextSpan(text: 'Welcome Back! '),
                  TextSpan(text: 'Let\'s Share', style: TextStyle(color: AppColors.orange)),
                  TextSpan(text: ' More Meals Together'),
                ]),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.25),
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(hintText: ref.t('Email')),
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                decoration: InputDecoration(
                  hintText: ref.t('Password'),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
              ),
              const SizedBox(height: 6),
              Row(children: [
                Checkbox(value: _remember, activeColor: AppColors.orange, onChanged: (v) => setState(() => _remember = v ?? false)),
                Text(ref.t('Remember Me'), style: const TextStyle(color: AppColors.textGrey)),
                const Spacer(),
                TextButton(onPressed: _forgot, child: Text(ref.t('Forgot Password?'))),
              ]),
              const SizedBox(height: 12),
              PrimaryButton(label: ref.t('Login'), loading: _loading, onPressed: _login),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('Don\'t have an account? ', style: TextStyle(color: AppColors.textGrey)),
                GestureDetector(
                  onTap: () => context.go('/register'),
                  child: Text(ref.t('Register Now'), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

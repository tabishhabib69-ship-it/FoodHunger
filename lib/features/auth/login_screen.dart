import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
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
    final repo = ref.read(repoProvider);
    final ok = await runAction(context, () async {
      final prefs = await SharedPreferences.getInstance();
      if (_remember) {
        await prefs.setString('remembered_email', _email.text.trim());
      } else {
        await prefs.remove('remembered_email');
      }
      await repo.signIn(_email.text.trim(), _password.text);
    }, done: 'Login successful. You\'re all set to make a difference!'.tr);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) context.go('/home');
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!email.contains('@')) return toast(context, 'Enter your email first'.tr, error: true);
    await runAction(context, () => ref.read(repoProvider).resetPassword(email),
        done: 'Password reset email sent. Open the link to set a new password.'.tr);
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
        leading: BackButton(onPressed: () => context.go('/onboarding')),
        actions: [
          TextButton(
            onPressed: () => setLanguage(ref, lang == 'en' ? 'ur' : 'en'),
            child: Text(lang == 'en' ? 'اردو' : 'English'),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentBox(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 12),
                Text(ref.t('Welcome Back! Let\'s Share More Meals Together'),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.35)),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(hintText: ref.t('Email')),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email'.tr : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  onFieldSubmitted: (_) => _login(),
                  decoration: InputDecoration(
                    hintText: ref.t('Password'),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters'.tr : null,
                ),
                const SizedBox(height: 6),
                Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Checkbox(value: _remember, activeColor: AppColors.orange, onChanged: (v) => setState(() => _remember = v ?? false)),
                    Flexible(child: Text(ref.t('Remember Me'), style: const TextStyle(color: AppColors.textGrey))),
                  ]),
                  TextButton(onPressed: _forgot, child: Text(ref.t('Forgot Password?'))),
                ]),
                const SizedBox(height: 12),
                PrimaryButton(label: ref.t('Login'), loading: _loading, onPressed: _login),
                const SizedBox(height: 18),
                Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(ref.t('Don\'t have an account?'), style: const TextStyle(color: AppColors.textGrey)),
                  TextButton(
                    onPressed: () => context.go('/register'),
                    child: Text(ref.t('Register Now'), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

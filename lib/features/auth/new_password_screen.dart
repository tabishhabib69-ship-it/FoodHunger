import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

/// Set while the app was opened from a password recovery link.
final passwordRecovery = ValueNotifier<bool>(false);

class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});
  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_first.text.length < 6) return toast(context, 'Password must be at least 6 characters'.tr, error: true);
    if (_first.text != _second.text) return toast(context, 'The passwords do not match'.tr, error: true);
    setState(() => _loading = true);
    final ok = await runAction(context, () => ref.read(repoProvider).setNewPassword(_first.text), done: 'Password changed'.tr);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      passwordRecovery.value = false;
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: ref.t('Set new password'),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          TextField(controller: _first, obscureText: true, decoration: InputDecoration(labelText: 'New password'.tr)),
          const SizedBox(height: 12),
          TextField(controller: _second, obscureText: true, decoration: InputDecoration(labelText: 'Repeat new password'.tr)),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Set new password'.tr, loading: _loading, onPressed: _save),
        ]),
      );
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'image_pick.dart';

/// Profile for every role: name, phone, photo, language, password, sign out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return AppPage(
      title: ref.t('My profile'),
      body: profile.body((p) => p == null ? EmptyState('Profile not found'.tr) : _ProfileForm(p, key: ValueKey(p.id))),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm(this.profile, {super.key});
  final Profile profile;
  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _phone = TextEditingController(text: widget.profile.phone);
  final _current = TextEditingController();
  final _next = TextEditingController();
  Uint8List? _photo;
  bool _saving = false, _changing = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _current, _next]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return toast(context, 'Enter your name'.tr, error: true);
    setState(() => _saving = true);
    final ok = await runAction(context, () async {
      final repo = ref.read(repoProvider);
      final url = _photo == null ? null : await repo.uploadImage(_photo!, folder: 'avatars');
      await repo.updateProfile(fullName: _name.text.trim(), phone: _phone.text.trim(), avatarUrl: url);
    }, done: 'Profile saved'.tr);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) ref.invalidate(profileProvider);
  }

  Future<void> _changePassword() async {
    if (_next.text.length < 6) return toast(context, 'Password must be at least 6 characters'.tr, error: true);
    setState(() => _changing = true);
    final ok = await runAction(context, () => ref.read(repoProvider).changePassword(_current.text, _next.text),
        done: 'Password changed'.tr);
    if (!mounted) return;
    setState(() {
      _changing = false;
      if (ok) {
        _current.clear();
        _next.clear();
      }
    });
  }

  Future<void> _signOut() async {
    if (!await confirmDialog(context, 'Sign out?'.tr)) return;
    if (!mounted) return;
    ref.read(shellTabProvider.notifier).state = 0;
    await runAction(context, () => ref.read(repoProvider).signOut());
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final lang = ref.watch(langProvider);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Center(
        child: Stack(children: [
          _photo != null
              ? CircleAvatar(radius: 48, backgroundImage: MemoryImage(_photo!))
              : Avatar(url: p.avatarUrl, name: p.fullName, radius: 48),
          PositionedDirectional(
            end: -4,
            bottom: -4,
            child: IconButton.filled(
              tooltip: 'Change photo'.tr,
              style: IconButton.styleFrom(backgroundColor: AppColors.orange),
              onPressed: () async {
                final b = await pickImage(context, ImageSource.gallery);
                if (b != null) setState(() => _photo = b);
              },
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 4),
      Text(p.email, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey)),
      const SizedBox(height: 16),
      TextField(controller: _name, decoration: InputDecoration(labelText: 'Full name'.tr)),
      const SizedBox(height: 12),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'Phone'.tr)),
      const SizedBox(height: 12),
      PrimaryButton(label: 'Save changes'.tr, loading: _saving, onPressed: _save),
      SectionTitle('Language'.tr),
      Wrap(spacing: 8, children: [
        for (final (code, label) in const [('en', 'English'), ('ur', 'اردو')])
          ChoiceChip(label: Text(label), selected: lang == code, onSelected: (_) => setLanguage(ref, code)),
      ]),
      if (!p.isAdmin)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.star_border, color: AppColors.orange),
          title: Text('Feedback & ratings'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/feedback-list'),
        ),
      SectionTitle('Change password'.tr),
      TextField(controller: _current, obscureText: true, decoration: InputDecoration(labelText: 'Current password'.tr)),
      const SizedBox(height: 12),
      TextField(controller: _next, obscureText: true, decoration: InputDecoration(labelText: 'New password'.tr)),
      const SizedBox(height: 12),
      PrimaryButton(label: 'Change password'.tr, loading: _changing, onPressed: _changePassword),
      const SizedBox(height: 24),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(48)),
        onPressed: _signOut,
        icon: const Icon(Icons.logout),
        label: Text(ref.t('Logout')),
      ),
    ]);
  }
}

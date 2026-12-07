import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

/// "Donate" tab = the Post Food form.
class PostFoodTab extends ConsumerStatefulWidget {
  const PostFoodTab({super.key});
  @override
  ConsumerState<PostFoodTab> createState() => _PostFoodTabState();
}

class _PostFoodTabState extends ConsumerState<PostFoodTab> {
  final _name = TextEditingController();
  String? _type;
  String _category = 'Veg';
  double _qty = 10;
  late DateTime _cooked;
  late DateTime _expiry;
  Uint8List? _image;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _resetTimes();
  }

  void _resetTimes() {
    _cooked = DateTime.now();
    _expiry = _cooked.add(const Duration(hours: 3));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isCooked) async {
    final base = isCooked ? _cooked : _expiry;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(base));
    if (t == null) return;
    var picked = DateTime(base.year, base.month, base.day, t.hour, t.minute);
    setState(() {
      if (isCooked) {
        _cooked = picked;
        if (!_expiry.isAfter(_cooked)) _expiry = _cooked.add(const Duration(hours: 3));
      } else {
        while (!picked.isAfter(_cooked)) {
          picked = picked.add(const Duration(days: 1));
        }
        _expiry = picked;
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(source: source, imageQuality: 70, maxWidth: 1280);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      setState(() => _image = bytes);
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  Future<void> _save() async {
    final me = ref.read(profileProvider).valueOrNull;
    if (me == null) return;
    if (!me.hasSpot) {
      toast(context, 'Please confirm your Hungerspot first', error: true);
      ref.read(shellTabProvider.notifier).state = 2;
      return;
    }
    if (_name.text.trim().isEmpty) {
      toast(context, 'Enter a meal name', error: true);
      return;
    }
    if (_type == null) {
      toast(context, 'Choose a meal type', error: true);
      return;
    }
    if (!_expiry.isAfter(DateTime.now())) {
      toast(context, 'Expiry time must be in the future', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final repo = ref.read(repoProvider);
      String? url;
      if (_image != null) url = await repo.uploadImage(_image!, folder: 'food');
      await repo.postFood(
        me: me,
        name: _name.text.trim(),
        type: _type!,
        category: _category,
        qty: _qty.round(),
        cooked: _cooked,
        expiry: _expiry,
        imageUrl: url,
      );
      if (!mounted) return;
      toast(context, 'Food donation posted!');
      setState(() {
        _name.clear();
        _type = null;
        _image = null;
        _qty = 10;
        _resetTimes();
      });
      ref.read(shellTabProvider.notifier).state = 0;
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  Widget _timeTile(String label, DateTime t, VoidCallback onTap) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 4),
              Text(TimeOfDay.fromDateTime(t).format(context),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(ref.t('Post Food')), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _label('Meal name'),
          VoiceTextField(controller: _name, label: 'Enter meal name'),
          _label('Meal type'),
          DropdownButtonFormField<String>(
            value: _type,
            hint: const Text('Choose meal type'),
            items: mealTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _type = v),
          ),
          _label('Meal category'),
          Row(children: [
            for (final c in ['Veg', 'Non-veg'])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: SizedBox(width: double.infinity, child: Text(c, textAlign: TextAlign.center)),
                    selected: _category == c,
                    selectedColor: AppColors.orange,
                    labelStyle: TextStyle(color: _category == c ? Colors.white : AppColors.orange, fontWeight: FontWeight.w600),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.orange),
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                ),
              ),
          ]),
          _label('Quantity: ${_qty.round()} Packs'),
          Slider(
            value: _qty,
            min: 1,
            max: 100,
            divisions: 99,
            activeColor: AppColors.orange,
            label: '${_qty.round()}',
            onChanged: (v) => setState(() => _qty = v),
          ),
          const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('1 Pack', style: TextStyle(fontSize: 11, color: AppColors.textGrey)),
            Text('100 Packs', style: TextStyle(fontSize: 11, color: AppColors.textGrey)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            _timeTile('Cooked Time', _cooked, () => _pickTime(true)),
            const SizedBox(width: 12),
            _timeTile('Expiry Time', _expiry, () => _pickTime(false)),
          ]),
          _label('Add image'),
          Row(children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColors.orange.withOpacity(.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
                image: _image != null ? DecorationImage(image: MemoryImage(_image!), fit: BoxFit.cover) : null,
              ),
              child: _image == null ? const Icon(Icons.add, size: 36, color: AppColors.orange) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), foregroundColor: AppColors.orange),
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choose from gallery'),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44), backgroundColor: AppColors.orange, foregroundColor: Colors.white),
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Open camera'),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 24),
          PrimaryButton(label: ref.t('Save Food Donation'), loading: _loading, onPressed: _save),
        ],
      ),
    );
  }
}

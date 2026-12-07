import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/geo.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/image_pick.dart';

/// Used both to post new food and to edit a pending donation.
class FoodForm extends ConsumerStatefulWidget {
  const FoodForm({super.key, this.food, required this.onSaved});
  final FoodPost? food;
  final VoidCallback onSaved;
  @override
  ConsumerState<FoodForm> createState() => _FoodFormState();
}

class _FoodFormState extends ConsumerState<FoodForm> {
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
    _reset();
  }

  void _reset() {
    final f = widget.food;
    _name.text = f?.mealName ?? '';
    _type = (f != null && mealTypes.contains(f.mealType)) ? f.mealType : null;
    _category = f?.category ?? 'Veg';
    _qty = (f?.quantity ?? 10).clamp(1, 100).toDouble();
    _cooked = f?.cookedTime ?? DateTime.now();
    _expiry = f?.expiryTime ?? _cooked.add(const Duration(hours: 3));
    _image = null;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(bool isCooked) async {
    final now = DateTime.now();
    final current = isCooked ? _cooked : _expiry;
    final first = isCooked ? now.subtract(const Duration(hours: AppConfig.maxCookedAgeHours)) : _cooked;
    final last = isCooked ? now : now.add(const Duration(days: 7));
    final day = (DateTime d) => DateTime(d.year, d.month, d.day);
    var initial = day(current);
    if (initial.isBefore(day(first))) initial = day(first);
    if (initial.isAfter(day(last))) initial = day(last);

    final d = await showDatePicker(context: context, initialDate: initial, firstDate: day(first), lastDate: day(last));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(current));
    if (t == null || !mounted) return;
    final picked = DateTime(d.year, d.month, d.day, t.hour, t.minute);

    if (isCooked) {
      if (picked.isAfter(DateTime.now())) return toast(context, 'Cooked time cannot be in the future'.tr, error: true);
      if (picked.isBefore(first)) return toast(context, 'Food cooked more than 24 hours ago cannot be donated'.tr, error: true);
      setState(() {
        _cooked = picked;
        if (!_expiry.isAfter(_cooked)) _expiry = _cooked.add(const Duration(hours: 3));
      });
    } else {
      if (!picked.isAfter(_cooked)) return toast(context, 'Expiry time must be after the cooked time'.tr, error: true);
      setState(() => _expiry = picked);
    }
  }

  String? _problem() {
    if (_name.text.trim().isEmpty) return 'Enter a meal name';
    if (_type == null) return 'Choose a meal type';
    // an unchanged cooked time may be older than 24 h when only editing other fields
    final unchanged = widget.food != null && _cooked == widget.food!.cookedTime && _expiry == widget.food!.expiryTime;
    return unchanged ? null : checkFoodTimes(_cooked, _expiry);
  }

  Future<void> _save() async {
    final me = ref.read(profileProvider).valueOrNull;
    if (me == null) return;
    if (widget.food == null && !me.hasSpot) {
      toast(context, 'Please pin your pickup location in Hungerspot first'.tr, error: true);
      ref.read(shellTabProvider.notifier).state = 2;
      return;
    }
    final problem = _problem();
    if (problem != null) return toast(context, problem.tr, error: true);

    setState(() => _loading = true);
    final ok = await runAction(context, () async {
      final repo = ref.read(repoProvider);
      final url = _image == null ? null : await repo.uploadImage(_image!, folder: 'food');
      final food = widget.food;
      if (food == null) {
        await repo.postFood(
            me: me, name: _name.text.trim(), type: _type!, category: _category, qty: _qty.round(), cooked: _cooked, expiry: _expiry, imageUrl: url);
      } else {
        await repo.updateFood(food.id,
            name: _name.text.trim(), type: _type!, category: _category, qty: _qty.round(), cooked: _cooked, expiry: _expiry, imageUrl: url);
      }
    }, done: widget.food == null ? 'Food donation posted!'.tr : 'Donation updated'.tr);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (ok && widget.food == null) _reset();
    });
    if (ok) widget.onSaved();
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  Widget _timeTile(String label, DateTime t, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 4),
            Text(fmtTime(t), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            Text(fmtDate(t), style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    ref.watch(langProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _label('Meal name'.tr),
        VoiceTextField(controller: _name, label: 'Enter meal name'.tr),
        _label('Meal type'.tr),
        DropdownButtonFormField<String>(
          key: ValueKey(_type),
          initialValue: _type,
          isExpanded: true,
          hint: Text('Choose meal type'.tr),
          items: [for (final e in mealTypes) DropdownMenuItem(value: e, child: Text(e.tr))],
          onChanged: (v) => setState(() => _type = v),
        ),
        _label('Meal category'.tr),
        Row(children: [
          for (final c in ['Veg', 'Non-veg'])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  label: SizedBox(width: double.infinity, child: Text(c.tr, textAlign: TextAlign.center)),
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
        _label('Quantity: {n} packs'.trf({'n': _qty.round()})),
        Slider(
          value: _qty,
          min: 1,
          max: 100,
          divisions: 99,
          activeColor: AppColors.orange,
          label: '${_qty.round()}',
          onChanged: (v) => setState(() => _qty = v),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: _timeTile('Cooked Time'.tr, _cooked, () => _pickDateTime(true))),
          const SizedBox(width: 12),
          Expanded(child: _timeTile('Expiry Time'.tr, _expiry, () => _pickDateTime(false))),
        ]),
        _label(widget.food == null ? 'Add image'.tr : 'Replace image'.tr),
        ImagePickField(bytes: _image, url: widget.food?.imageUrl, onPicked: (b) => setState(() => _image = b)),
        const SizedBox(height: 24),
        PrimaryButton(
          label: widget.food == null ? 'Save Food Donation'.tr : 'Save changes'.tr,
          loading: _loading,
          onPressed: _save,
        ),
      ],
    );
  }
}

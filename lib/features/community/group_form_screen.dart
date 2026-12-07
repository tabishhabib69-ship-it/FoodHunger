import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../shared/image_pick.dart';
import '../shared/location_picker.dart';
import 'groups_tab.dart';

/// Create a group, or edit it when [groupId] is given.
class GroupFormScreen extends ConsumerWidget {
  const GroupFormScreen({super.key, this.groupId});
  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.t(groupId == null ? 'New Group' : 'Edit group');
    if (groupId == null) return AppPage(title: title, body: const _GroupForm());
    final groups = ref.watch(groupsProvider);
    return AppPage(
      title: title,
      fallback: '/group-info/$groupId',
      body: groups.body((all) {
        final g = all.where((g) => g.id == groupId).firstOrNull;
        return g == null ? EmptyState('Group not found'.tr) : _GroupForm(group: g, key: ValueKey(g.id));
      }),
    );
  }
}

class _GroupForm extends ConsumerStatefulWidget {
  const _GroupForm({super.key, this.group});
  final GroupM? group;
  @override
  ConsumerState<_GroupForm> createState() => _GroupFormState();
}

class _GroupFormState extends ConsumerState<_GroupForm> {
  late final _name = TextEditingController(text: widget.group?.name);
  late final _desc = TextEditingController(text: widget.group?.description);
  late bool _public = widget.group?.isPublic ?? true;
  late String _audience = widget.group?.audience ?? 'everyone';
  late bool _limit = widget.group?.areaKm != null;
  late double _km = (widget.group?.areaKm ?? 10).clamp(1, 50).toDouble();
  late double? _lat = widget.group?.areaLat;
  late double? _lng = widget.group?.areaLng;
  String _area = '';
  Uint8List? _photo;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickArea() async {
    final p = await pickLocation(context, lat: _lat, lng: _lng);
    if (p != null) {
      setState(() {
        _lat = p.lat;
        _lng = p.lng;
        _area = p.address;
      });
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return toast(context, 'Enter a group name'.tr, error: true);
    if (_limit && _lat == null) return toast(context, 'Choose the centre of the area on the map'.tr, error: true);
    setState(() => _busy = true);
    final ok = await runAction(context, () async {
      final repo = ref.read(repoProvider);
      final url = _photo == null ? null : await repo.uploadImage(_photo!, folder: 'groups');
      await repo.saveGroup(
        id: widget.group?.id,
        name: _name.text.trim(),
        description: _desc.text.trim(),
        isPublic: _public,
        audience: _audience,
        photoUrl: url,
        areaLat: _lat,
        areaLng: _lng,
        areaKm: _limit ? _km.roundToDouble() : null,
      );
    }, done: (widget.group == null ? 'Group created' : 'Group saved').tr);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) goBack(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(langProvider);
    return ListView(padding: const EdgeInsets.all(16), children: [
      ImagePickField(bytes: _photo, url: widget.group?.photoUrl, onPicked: (b) => setState(() => _photo = b)),
      const SizedBox(height: 14),
      TextField(controller: _name, decoration: InputDecoration(labelText: 'Group name'.tr)),
      const SizedBox(height: 12),
      TextField(controller: _desc, maxLines: 3, decoration: InputDecoration(labelText: 'Description'.tr)),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _audience,
        isExpanded: true,
        decoration: InputDecoration(labelText: 'Who can join'.tr),
        items: [for (final a in ['everyone', 'donors', 'receivers']) DropdownMenuItem(value: a, child: Text(audienceLabel(a)))],
        onChanged: (v) => setState(() => _audience = v ?? 'everyone'),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text((_public ? 'Public group' : 'Private group').tr),
        subtitle: Text((_public ? 'Anyone who matches can join at once' : 'People ask to join, or you invite them').tr),
        value: _public,
        onChanged: (v) => setState(() => _public = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text('Limit to an area'.tr),
        value: _limit,
        onChanged: (v) => setState(() => _limit = v),
      ),
      if (_limit) ...[
        Text('Within {d}'.trf({'d': fmtKm(_km.roundToDouble())})),
        Slider(value: _km, min: 1, max: 50, divisions: 49, activeColor: AppColors.orange, onChanged: (v) => setState(() => _km = v)),
        OutlinedButton.icon(
          onPressed: _pickArea,
          icon: const Icon(Icons.location_on_outlined),
          label: Text((_lat == null ? 'Choose on map' : 'Change area centre').tr),
        ),
        if (_area.isNotEmpty) Text(_area, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey)),
      ],
      const SizedBox(height: 20),
      PrimaryButton(label: (widget.group == null ? 'Create group' : 'Save changes').tr, loading: _busy, onPressed: _save),
    ]);
  }
}

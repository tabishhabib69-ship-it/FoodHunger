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

/// Create an event, or edit it when [eventId] is given.
class CreateEventScreen extends ConsumerWidget {
  const CreateEventScreen({super.key, this.eventId});
  final String? eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.t(eventId == null ? 'Create Event' : 'Edit event');
    final me = ref.watch(profileProvider).valueOrNull;
    if (me != null && !me.isDonor && !me.isAdmin) {
      return AppPage(title: title, body: EmptyState('Only donors can organise events'.tr));
    }
    if (eventId == null) return AppPage(title: title, body: _EventForm(key: ValueKey(me?.id), organizer: me?.fullName ?? ''));
    final events = ref.watch(eventsProvider);
    return AppPage(
      title: title,
      fallback: '/event/$eventId',
      body: events.body((all) {
        final e = all.where((e) => e.id == eventId).firstOrNull;
        return e == null ? EmptyState('Event not found'.tr) : _EventForm(key: ValueKey(e.id), event: e, organizer: e.organizerName);
      }),
    );
  }
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({super.key, this.event, required this.organizer});
  final EventM? event;
  final String organizer;
  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm> {
  late final _title = TextEditingController(text: widget.event?.title);
  late final _desc = TextEditingController(text: widget.event?.description);
  late final _location = TextEditingController(text: widget.event?.location);
  late final _organizer = TextEditingController(text: widget.organizer);
  late final _capacity = TextEditingController(text: widget.event?.capacity?.toString());
  late DateTime _date = widget.event?.eventDate ?? DateTime.now().add(const Duration(days: 1));
  late double? _lat = widget.event?.lat;
  late double? _lng = widget.event?.lng;
  Uint8List? _image;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_title, _desc, _location, _organizer, _capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context, initialDate: _date.isBefore(now) ? now : _date, firstDate: now, lastDate: now.add(const Duration(days: 365)));
    if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    if (t != null) setState(() => _date = DateTime(_date.year, _date.month, _date.day, t.hour, t.minute));
  }

  Future<void> _pickVenue() async {
    final p = await pickLocation(context, lat: _lat, lng: _lng);
    if (p != null) {
      setState(() {
        _lat = p.lat;
        _lng = p.lng;
        _location.text = p.address;
      });
    }
  }

  Future<void> _save() async {
    if ([_title, _desc, _location, _organizer].any((c) => c.text.trim().isEmpty)) {
      return toast(context, 'Please fill in all the fields'.tr, error: true);
    }
    final cap = _capacity.text.trim().isEmpty ? null : int.tryParse(_capacity.text.trim());
    if (_capacity.text.trim().isNotEmpty && (cap == null || cap < 1)) {
      return toast(context, 'Capacity must be a number above zero'.tr, error: true);
    }
    if (!_date.isAfter(DateTime.now())) return toast(context, 'Choose a time in the future'.tr, error: true);
    setState(() => _loading = true);
    final ok = await runAction(context, () async {
      final repo = ref.read(repoProvider);
      final url = _image == null ? null : await repo.uploadImage(_image!, folder: 'events');
      await repo.saveEvent(
        id: widget.event?.id,
        title: _title.text.trim(),
        description: _desc.text.trim(),
        date: _date,
        location: _location.text.trim(),
        organizer: _organizer.text.trim(),
        lat: _lat,
        lng: _lng,
        capacity: cap,
        imageUrl: url,
      );
    }, done: (widget.event == null ? 'Event created' : 'Event saved').tr);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) goBack(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(langProvider);
    final dateStyle = OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), foregroundColor: AppColors.orange);
    return ListView(padding: const EdgeInsets.all(16), children: [
      ImagePickField(bytes: _image, url: widget.event?.imageUrl, onPicked: (b) => setState(() => _image = b)),
      const SizedBox(height: 14),
      TextField(controller: _title, decoration: InputDecoration(labelText: 'Event title'.tr)),
      const SizedBox(height: 12),
      TextField(controller: _desc, maxLines: 3, decoration: InputDecoration(labelText: 'Description'.tr)),
      const SizedBox(height: 12),
      TextField(
        controller: _location,
        decoration: InputDecoration(
          labelText: 'Venue'.tr,
          suffixIcon: IconButton(tooltip: 'Choose on map'.tr, onPressed: _pickVenue, icon: const Icon(Icons.map_outlined)),
        ),
      ),
      const SizedBox(height: 12),
      TextField(controller: _organizer, decoration: InputDecoration(labelText: 'Organized by'.tr)),
      const SizedBox(height: 12),
      TextField(controller: _capacity, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Capacity (optional)'.tr)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: _pickDate, style: dateStyle, child: Text(fmtDate(_date), textAlign: TextAlign.center))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton(onPressed: _pickTime, style: dateStyle, child: Text(fmtTime(_date), textAlign: TextAlign.center))),
      ]),
      const SizedBox(height: 24),
      PrimaryButton(label: (widget.event == null ? 'Create Event' : 'Save changes').tr, loading: _loading, onPressed: _save),
    ]);
  }
}

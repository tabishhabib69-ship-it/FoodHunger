import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../awareness/awareness_screen.dart';

/// Admin CRUD for awareness posts.
class AwarenessManageScreen extends ConsumerWidget {
  const AwarenessManageScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [AwarenessPost? existing]) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final content = TextEditingController(text: existing?.content ?? '');
    String category = existing?.category ?? awarenessCategories.first;
    String audience = existing?.audience ?? 'All';
    Uint8List? image;
    bool busy = false;

    await showDialog(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setS) => AlertDialog(
          title: Text(existing == null ? 'Add Awareness Post' : 'Edit Post'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: title, decoration: const InputDecoration(labelText: 'Title *', hintText: 'Enter title')),
              const SizedBox(height: 10),
              TextField(controller: content, maxLines: 4, decoration: const InputDecoration(labelText: 'Content *', hintText: 'Enter content')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: awarenessCategories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) => setS(() => category = v ?? category),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: audience,
                decoration: const InputDecoration(labelText: 'Audience'),
                items: awarenessAudiences.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) => setS(() => audience = v ?? audience),
              ),
              const SizedBox(height: 10),
              const Text('Image (optional)', style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
              if (image != null) Padding(padding: const EdgeInsets.only(top: 6), child: Image.memory(image!, height: 90)),
              TextButton.icon(
                onPressed: () async {
                  final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1280);
                  if (x != null) {
                    final b = await x.readAsBytes();
                    setS(() => image = b);
                  }
                },
                icon: const Icon(Icons.image_outlined),
                label: const Text('Pick image'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx), child: Text(ref.t('Cancel'))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white),
              onPressed: busy
                  ? null
                  : () async {
                      if (title.text.trim().isEmpty || content.text.trim().isEmpty) {
                        toast(dctx, 'Title and content are required', error: true);
                        return;
                      }
                      setS(() => busy = true);
                      try {
                        final repo = ref.read(repoProvider);
                        String? url;
                        if (image != null) url = await repo.uploadImage(image!, folder: 'awareness');
                        await repo.saveAwareness(
                          id: existing?.id,
                          title: title.text.trim(),
                          content: content.text.trim(),
                          category: category,
                          audience: audience,
                          imageUrl: url,
                        );
                        if (dctx.mounted) Navigator.pop(dctx);
                        if (context.mounted) toast(context, existing == null ? 'Post added successfully' : 'Post updated');
                      } catch (e) {
                        setS(() => busy = false);
                        if (dctx.mounted) toast(dctx, errText(e), error: true);
                      }
                    },
              child: Text(existing == null ? ref.t('Add') : ref.t('Save')),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    content.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(awarenessProvider);
    return Scaffold(
      appBar: orangeAppBar(ref.t('Awareness Posts'), actions: [IconButton(icon: const Icon(Icons.add), onPressed: () => _edit(context, ref))]),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        onPressed: () => _edit(context, ref),
        child: const Icon(Icons.add),
      ),
      body: posts.body((list) {
        if (list.isEmpty) return const EmptyState('No awareness posts yet.\nTap + to add one.', icon: Icons.lightbulb_outline);
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final p = list[i];
            return AwarenessCard(
              p,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit, color: AppColors.orange, size: 20),
                  onPressed: () => _edit(context, ref, p),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, color: AppColors.red, size: 20),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: const Text('Delete post?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(ref.t('Cancel'))),
                          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete', style: TextStyle(color: AppColors.red))),
                        ],
                      ),
                    );
                    if (ok == true) await ref.read(repoProvider).deleteAwareness(p.id);
                  },
                ),
              ]),
            );
          },
        );
      }),
    );
  }
}

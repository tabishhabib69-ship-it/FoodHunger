import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

/// Community feed: posts, likes, comments, report.
class ExploreTab extends ConsumerWidget {
  const ExploreTab({super.key});

  Future<void> _newPost(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    Uint8List? image;
    bool busy = false;
    await showDialog(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setS) => AlertDialog(
          title: const Text('Share with the community'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: ctrl, maxLines: 4, decoration: const InputDecoration(hintText: 'What\'s on your mind?')),
              const SizedBox(height: 10),
              if (image != null) ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(image!, height: 120)),
              TextButton.icon(
                onPressed: () async {
                  final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1280);
                  if (x != null) {
                    final b = await x.readAsBytes();
                    setS(() => image = b);
                  }
                },
                icon: const Icon(Icons.image_outlined),
                label: const Text('Add image (optional)'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange, foregroundColor: Colors.white),
              onPressed: busy
                  ? null
                  : () async {
                      if (ctrl.text.trim().isEmpty) return;
                      setS(() => busy = true);
                      try {
                        final repo = ref.read(repoProvider);
                        final me = ref.read(profileProvider).valueOrNull;
                        String? url;
                        if (image != null) url = await repo.uploadImage(image!, folder: 'posts');
                        await repo.createPost(me?.fullName ?? '', ctrl.text.trim(), url);
                        ref.invalidate(postsProvider);
                        if (dctx.mounted) Navigator.pop(dctx);
                      } catch (e) {
                        setS(() => busy = false);
                        if (dctx.mounted) toast(dctx, errText(e), error: true);
                      }
                    },
              child: const Text('Post'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _report(BuildContext context, WidgetRef ref, Map<String, dynamic> post) async {
    String reason = reportReasons.first;
    await showDialog(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setS) => AlertDialog(
          title: const Text('Report post'),
          content: DropdownButtonFormField<String>(
            value: reason,
            isExpanded: true,
            items: reportReasons.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (v) => setS(() => reason = v ?? reason),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white),
              onPressed: () async {
                try {
                  await ref.read(repoProvider).report(
                        targetType: 'post',
                        targetId: post['id'] as String,
                        ownerId: post['author_id'] as String?,
                        title: (post['content'] as String).length > 40 ? '${(post['content'] as String).substring(0, 40)}…' : post['content'] as String,
                        reason: reason,
                      );
                  if (dctx.mounted) Navigator.pop(dctx);
                  if (context.mounted) toast(context, 'Reported. Thank you!');
                } catch (e) {
                  if (dctx.mounted) toast(dctx, errText(e), error: true);
                }
              },
              child: const Text('Report'),
            ),
          ],
        ),
      ),
    );
  }

  void _comments(BuildContext context, WidgetRef ref, String postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _CommentsSheet(postId: postId, onChanged: () => ref.invalidate(postsProvider)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(postsProvider);
    final me = ref.watch(profileProvider).valueOrNull;
    final repo = ref.read(repoProvider);

    return Stack(children: [
      posts.body((list) {
        if (list.isEmpty) return const EmptyState('No posts yet. Be the first to share!', icon: Icons.forum_outlined);
        return RefreshIndicator(
          color: AppColors.orange,
          onRefresh: () async => ref.invalidate(postsProvider),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final p = list[i];
              final likes = (p['post_likes'] as List?) ?? [];
              final comments = (p['post_comments'] as List?) ?? [];
              final liked = likes.any((l) => l['user_id'] == repo.uid);
              final created = DateTime.parse(p['created_at'] as String).toLocal();
              return AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Avatar(name: (p['author_name'] ?? '') as String, radius: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text((p['author_name'] ?? 'User') as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(timeAgo(created), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                      ]),
                    ),
                    if (p['author_id'] != repo.uid)
                      IconButton(onPressed: () => _report(context, ref, p), icon: const Icon(Icons.flag_outlined, size: 20, color: AppColors.textGrey)),
                  ]),
                  const SizedBox(height: 8),
                  Text(p['content'] as String),
                  if (p['image_url'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(p['image_url'] as String, width: double.infinity, height: 180, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(children: [
                    TextButton.icon(
                      onPressed: () async {
                        await repo.toggleLike(p['id'] as String, liked);
                        ref.invalidate(postsProvider);
                      },
                      icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? AppColors.red : AppColors.textGrey, size: 20),
                      label: Text('${likes.length}', style: const TextStyle(color: AppColors.textGrey)),
                    ),
                    TextButton.icon(
                      onPressed: () => _comments(context, ref, p['id'] as String),
                      icon: const Icon(Icons.chat_bubble_outline, color: AppColors.textGrey, size: 20),
                      label: Text('${comments.length}', style: const TextStyle(color: AppColors.textGrey)),
                    ),
                  ]),
                ]),
              );
            },
          ),
        );
      }),
      Positioned(
        right: 16,
        bottom: 16,
        child: FloatingActionButton.extended(
          backgroundColor: AppColors.orange,
          foregroundColor: Colors.white,
          onPressed: me == null ? null : () => _newPost(context, ref),
          icon: const Icon(Icons.edit),
          label: const Text('Post'),
        ),
      ),
    ]);
  }
}

class _CommentsSheet extends ConsumerStatefulWidget {
  const _CommentsSheet({required this.postId, required this.onChanged});
  final String postId;
  final VoidCallback onChanged;
  @override
  ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _ctrl = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(repoProvider).comments(widget.postId);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final me = ref.read(profileProvider).valueOrNull;
    try {
      await ref.read(repoProvider).addComment(widget.postId, me?.fullName ?? '', text);
      _ctrl.clear();
      setState(() => _future = ref.read(repoProvider).comments(widget.postId));
      widget.onChanged();
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .6,
        child: Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('Comments', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.orange));
                final list = snap.data!;
                if (list.isEmpty) return const EmptyState('No comments yet', icon: Icons.chat_bubble_outline);
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: Avatar(name: (list[i]['user_name'] ?? '') as String, radius: 16),
                    title: Text((list[i]['user_name'] ?? '') as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    subtitle: Text(list[i]['content'] as String),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(child: TextField(controller: _ctrl, decoration: const InputDecoration(hintText: 'Write a comment…'))),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: AppColors.orange),
                onPressed: _send,
                icon: const Icon(Icons.send),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

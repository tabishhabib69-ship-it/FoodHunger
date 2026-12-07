import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/utils.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../shared/image_pick.dart';
import '../shared/report.dart';

/// Community feed: posts with photos, likes, comments, report.
class ExploreTab extends ConsumerWidget {
  const ExploreTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(langProvider);
    final posts = ref.watch(postsProvider);
    final me = ref.watch(profileProvider).valueOrNull;

    return Stack(children: [
      posts.body((list) => RefreshIndicator(
            color: AppColors.orange,
            onRefresh: () async => ref.invalidate(postsProvider),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 90), children: [
              if (list.isEmpty) EmptyState('No posts yet. Be the first to share!'.tr, icon: Icons.forum_outlined),
              for (final p in list) ContentBox(maxWidth: 640, child: _PostCard(p, key: ValueKey(p['id']))),
            ]),
          )),
      PositionedDirectional(
        end: 16,
        bottom: 16,
        child: FloatingActionButton.extended(
          heroTag: 'new-post',
          backgroundColor: AppColors.orange,
          foregroundColor: Colors.white,
          onPressed: me == null ? null : () => showDialog<void>(context: context, builder: (_) => const _NewPostDialog()),
          icon: const Icon(Icons.edit),
          label: Text('Post'.tr),
        ),
      ),
    ]);
  }
}

class _PostCard extends ConsumerWidget {
  const _PostCard(this.p, {super.key});
  final Map<String, dynamic> p;

  Future<void> _menu(BuildContext context, WidgetRef ref, String value) async {
    final repo = ref.read(repoProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final id = p['id'] as String;
    final content = p['content'] as String;
    final author = p['author_id'] as String?;
    var changed = false;
    switch (value) {
      case 'edit':
        final text = await textDialog(context, 'Edit post'.tr, initial: content, required: true, lines: 4);
        if (text == null || !context.mounted) return;
        changed = await runAction(context, () => repo.updatePost(id, text));
      case 'delete':
        if (!await confirmDialog(context, 'Delete this post?'.tr) || !context.mounted) return;
        changed = await runAction(context, () => repo.deletePost(id));
      case 'report':
        await reportContent(context, ref, type: 'post', id: id, ownerId: author, title: content);
      case 'report_user':
        await reportContent(context, ref, type: 'user', id: author!, ownerId: author, title: (p['author_name'] ?? '') as String);
    }
    if (changed) container.invalidate(postsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(repoProvider);
    final likes = (p['post_likes'] as List?) ?? const [];
    final comments = (p['post_comments'] as List?) ?? const [];
    final liked = likes.any((l) => l['user_id'] == repo.uid);
    final mine = p['author_id'] == repo.uid;
    final name = (p['author_name'] ?? '') as String;

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(name: name, radius: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(timeAgo(DateTime.parse(p['created_at'] as String).toLocal()),
                  style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
            ]),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => _menu(context, ref, v),
            itemBuilder: (_) => [
              if (mine) ...[
                PopupMenuItem(value: 'edit', child: Text('Edit'.tr)),
                PopupMenuItem(value: 'delete', child: Text('Delete'.tr)),
              ] else ...[
                PopupMenuItem(value: 'report', child: Text('Report post'.tr)),
                if (p['author_id'] != null) PopupMenuItem(value: 'report_user', child: Text('Report user'.tr)),
              ],
            ],
          ),
        ]),
        const SizedBox(height: 8),
        Text(p['content'] as String),
        if (p['image_url'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: AspectRatio(aspectRatio: 16 / 10, child: NetImage(p['image_url'] as String, radius: 12, icon: Icons.image_outlined)),
          ),
        const SizedBox(height: 6),
        Wrap(children: [
          TextButton.icon(
            onPressed: () async {
              final container = ProviderScope.containerOf(context, listen: false);
              await runAction(context, () => repo.toggleLike(p['id'] as String, liked));
              container.invalidate(postsProvider);
            },
            icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? AppColors.red : AppColors.textGrey, size: 20),
            label: Text('${likes.length}', style: const TextStyle(color: AppColors.textGrey)),
          ),
          TextButton.icon(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: AppColors.cream,
              builder: (_) => _CommentsSheet(postId: p['id'] as String),
            ),
            icon: const Icon(Icons.chat_bubble_outline, color: AppColors.textGrey, size: 20),
            label: Text('${comments.length}', style: const TextStyle(color: AppColors.textGrey)),
          ),
        ]),
      ]),
    );
  }
}

class _NewPostDialog extends ConsumerStatefulWidget {
  const _NewPostDialog();
  @override
  ConsumerState<_NewPostDialog> createState() => _NewPostDialogState();
}

class _NewPostDialogState extends ConsumerState<_NewPostDialog> {
  final _ctrl = TextEditingController();
  Uint8List? _image;
  bool _busy = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_ctrl.text.trim().isEmpty) return toast(context, 'Write something first'.tr, error: true);
    setState(() => _busy = true);
    final repo = ref.read(repoProvider);
    final name = ref.read(profileProvider).valueOrNull?.fullName ?? '';
    final ok = await runAction(context, () async {
      final url = _image == null ? null : await repo.uploadImage(_image!, folder: 'posts');
      await repo.createPost(name, _ctrl.text.trim(), url);
    });
    if (!mounted) return;
    if (ok) {
      ref.invalidate(postsProvider);
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Share with the community'.tr),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: _ctrl, maxLines: 4, decoration: InputDecoration(hintText: 'What\'s on your mind?'.tr)),
              const SizedBox(height: 10),
              ImagePickField(bytes: _image, onPicked: (b) => setState(() => _image = b)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel'.tr)),
          FilledButton(onPressed: _busy ? null : _post, child: Text('Post'.tr)),
        ],
      );
}

class _CommentsSheet extends ConsumerStatefulWidget {
  const _CommentsSheet({required this.postId});
  final String postId;
  @override
  ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>>? _list;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await ref.read(repoProvider).comments(widget.postId);
      if (mounted) setState(() => _list = list);
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  /// Runs a change, then refreshes the list and the comment count on the post.
  Future<bool> _change(Future<void> Function() action) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final ok = await runAction(context, action);
    if (ok) {
      container.invalidate(postsProvider);
      if (mounted) await _load();
    }
    return ok;
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final repo = ref.read(repoProvider);
    final name = ref.read(profileProvider).valueOrNull?.fullName ?? '';
    _ctrl.clear();
    final ok = await _change(() => repo.addComment(widget.postId, name, text));
    if (!ok && mounted) _ctrl.text = text;
  }

  Future<void> _menu(Map<String, dynamic> c, String value) async {
    final repo = ref.read(repoProvider);
    final id = c['id'] as String;
    switch (value) {
      case 'edit':
        final text = await textDialog(context, 'Edit comment'.tr, initial: c['content'] as String, required: true);
        if (text != null && mounted) await _change(() => repo.updateComment(id, text));
      case 'delete':
        if (await confirmDialog(context, 'Delete this comment?'.tr) && mounted) await _change(() => repo.deleteComment(id));
      case 'report':
        await reportContent(context, ref, type: 'comment', id: id, ownerId: c['user_id'] as String?, title: c['content'] as String);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    final myId = ref.read(repoProvider).uid;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .65,
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(14), child: Text('Comments'.tr, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
          Expanded(
            child: list == null
                ? const Center(child: CircularProgressIndicator(color: AppColors.orange))
                : list.isEmpty
                    ? SingleChildScrollView(child: EmptyState('No comments yet'.tr, icon: Icons.chat_bubble_outline))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final c = list[i];
                          final mine = c['user_id'] == myId;
                          return ListTile(
                            leading: Avatar(name: (c['user_name'] ?? '') as String, radius: 16),
                            title: Text((c['user_name'] ?? '') as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            subtitle: Text(c['content'] as String),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) => _menu(c, v),
                              itemBuilder: (_) => [
                                if (mine) ...[
                                  PopupMenuItem(value: 'edit', child: Text('Edit'.tr)),
                                  PopupMenuItem(value: 'delete', child: Text('Delete'.tr)),
                                ] else
                                  PopupMenuItem(value: 'report', child: Text('Report comment'.tr)),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: TextField(controller: _ctrl, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: 'Write a comment…'.tr)),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Send'.tr,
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

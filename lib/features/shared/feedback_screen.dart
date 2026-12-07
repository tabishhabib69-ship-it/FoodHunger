import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

/// Shown to donor and receiver after the food has been received.
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key, required this.requestId});
  final String requestId;
  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _msg = TextEditingController();
  int _stars = 0;
  bool _loading = false;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_stars == 0) return toast(context, 'Please select a star rating'.tr, error: true);
    final req = ref.read(requestProvider(widget.requestId)).valueOrNull;
    final me = ref.read(profileProvider).valueOrNull;
    if (req == null || me == null) return;
    setState(() => _loading = true);
    final ok = await runAction(
      context,
      () => ref.read(repoProvider).submitFeedback(r: req, role: me.role, name: me.fullName, rating: _stars, message: _msg.text.trim()),
      done: 'Thank you for your feedback!'.tr,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      ref.invalidate(feedbackProvider);
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = ref.watch(requestProvider(widget.requestId));
    final feedback = ref.watch(feedbackProvider).valueOrNull;
    final myId = ref.read(repoProvider).uid;
    return AppPage(
      title: ref.t('Feedback'),
      body: req.body((r) {
        if (r == null) return EmptyState('Request not found'.tr);
        if (r.status != 'completed') return EmptyState('Feedback opens after the food is received'.tr);
        final given = feedback != null &&
            feedback.any((f) => f.fromUser == myId && f.requestId == r.id);
        if (given) return EmptyState('You have already rated this pickup'.tr, icon: Icons.check_circle_outline);
        return ListView(padding: const EdgeInsets.all(20), children: [
          Text('How was your experience with {meal}?'.trf({'meal': r.mealName}),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Wrap(alignment: WrapAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i',
                onPressed: () => setState(() => _stars = i),
                icon: Icon(i <= _stars ? Icons.star : Icons.star_border, size: 36, color: AppColors.orange),
              ),
          ]),
          const SizedBox(height: 16),
          VoiceTextField(controller: _msg, label: 'Write your feedback'.tr, maxLines: 4),
          const SizedBox(height: 20),
          PrimaryButton(label: ref.t('Submit testimonial'), loading: _loading, onPressed: _submit),
          TextButton(onPressed: () => context.go('/home'), child: Text(ref.t('Skip'))),
        ]);
      }),
    );
  }
}

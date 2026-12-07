import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';

/// Shown to both donor and receiver after the food has been received.
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key, required this.requestId});
  final String requestId;
  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _name = TextEditingController();
  final _msg = TextEditingController();
  int _stars = 0;
  bool _loading = false;
  bool _nameSet = false;

  Future<void> _submit() async {
    if (_stars == 0) {
      toast(context, 'Please select a star rating', error: true);
      return;
    }
    final req = ref.read(requestProvider(widget.requestId)).valueOrNull;
    final me = ref.read(profileProvider).valueOrNull;
    if (req == null || me == null) return;
    setState(() => _loading = true);
    try {
      await ref.read(repoProvider).submitFeedback(
            requestId: req.id,
            foodId: req.foodId,
            toUser: me.id == req.donorId ? req.receiverId : req.donorId,
            role: me.role,
            name: _name.text.trim().isEmpty ? me.fullName : _name.text.trim(),
            rating: _stars,
            message: _msg.text.trim(),
          );
      if (mounted) {
        toast(context, 'Thank you for your feedback!');
        context.go('/home');
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _msg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(profileProvider).valueOrNull;
    if (!_nameSet && me != null) {
      _name.text = me.fullName;
      _nameSet = true;
    }
    return Scaffold(
      appBar: AppBar(title: Text(ref.t('Feedback')), leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.go('/home'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          const Text('Share your gratitude here!', style: TextStyle(fontSize: 16)),
          const SizedBox(height: 18),
          TextField(controller: _name, decoration: const InputDecoration(hintText: 'Enter your name')),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (int i = 1; i <= 5; i++)
              IconButton(
                iconSize: 38,
                onPressed: () => setState(() => _stars = i),
                icon: Icon(i <= _stars ? Icons.star : Icons.star_border, color: AppColors.orange),
              ),
          ]),
          const SizedBox(height: 10),
          TextField(controller: _msg, maxLines: 5, decoration: const InputDecoration(hintText: 'Write your feedback...')),
          const SizedBox(height: 20),
          PrimaryButton(label: ref.t('Submit testimonial'), color: AppColors.deepOrange, loading: _loading, onPressed: _submit),
          TextButton(onPressed: () => context.go('/home'), child: const Text('Skip')),
        ]),
      ),
    );
  }
}

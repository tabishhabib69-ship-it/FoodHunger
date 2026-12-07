import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../data/providers.dart';
import 'food_form.dart';

/// "Donate" tab = the Post Food form.
class PostFoodTab extends ConsumerWidget {
  const PostFoodTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(ref.t('Post Food')), automaticallyImplyLeading: false),
        body: ContentBox(child: FoodForm(onSaved: () => ref.read(shellTabProvider.notifier).state = 0)),
      );
}

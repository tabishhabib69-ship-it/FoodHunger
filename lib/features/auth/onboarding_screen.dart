import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _slides = [
    (Icons.restaurant, 'Welcome to', 'RESERVE',
        'Join RESERVE, a smart platform connecting donors and receivers to reduce food waste, fight hunger, and spread awareness about sustainable practices.'),
    (Icons.volunteer_activism, 'Donate', 'Surplus Food',
        'Post leftover meals in seconds with a photo, quantity and expiry time so nothing goes to waste.'),
    (Icons.location_on, 'Track in', 'Real Time',
        'Pin your spot on the map and follow the pickup live until the food reaches the receiver.'),
    (Icons.groups, 'Build a', 'Community',
        'Join groups and events, learn from awareness campaigns and make an impact together.'),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) {
                final s = _slides[i];
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.orange.withOpacity(.15)),
                      child: Icon(s.$1, size: 96, color: AppColors.orange),
                    ),
                    const SizedBox(height: 40),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${s.$2.tr} '),
                        TextSpan(text: s.$3.tr, style: const TextStyle(color: AppColors.orange)),
                      ]),
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    Text(s.$4.tr, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey, height: 1.5)),
                  ]),
                  ),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (int i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(4),
                width: i == _index ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.orange : AppColors.orange.withOpacity(.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              TextButton(onPressed: () => context.go('/login'), child: Text(ref.t('Skip'))),
              TextButton(
                onPressed: () {
                  if (last) {
                    context.go('/login');
                  } else {
                    _page.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                  }
                },
                child: Text(last ? ref.t('Get Started') : ref.t('Next')),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

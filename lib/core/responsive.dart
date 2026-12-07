import 'package:flutter/material.dart';

enum ScreenSize { compact, medium, expanded }

/// compact < 600, medium 600-1024, expanded > 1024.
class Responsive {
  static ScreenSize of(BuildContext context) => forWidth(MediaQuery.sizeOf(context).width);

  static ScreenSize forWidth(double w) => w < 600
      ? ScreenSize.compact
      : w <= 1024
          ? ScreenSize.medium
          : ScreenSize.expanded;

  static bool isExpanded(BuildContext context) => of(context) == ScreenSize.expanded;

  /// Card columns for the space a list actually gets.
  static int columns(double width) => width < 560
      ? 1
      : width < 860
          ? 2
          : width < 1160
              ? 3
              : 4;

  static const formWidth = 480.0;
  static const listWidth = 1200.0;
}

/// Centres its child and limits the width on large screens.
class ContentBox extends StatelessWidget {
  const ContentBox({super.key, required this.child, this.maxWidth = Responsive.formWidth});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: SizedBox(width: double.infinity, child: child)),
      );
}

/// Cards in 1-4 equal columns. Heights follow the content, so large text cannot overflow.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, this.spacing = 12});
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final cols = Responsive.columns(c.maxWidth);
        final w = (c.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [for (final child in children) SizedBox(width: w.floorToDouble(), child: child)],
        );
      });
}

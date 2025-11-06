import 'package:flutter/material.dart';

/// BrandTitle shows the PNG logo next to the MindMesh title text.
/// Designed for use in AppBars. Uses a Hero to animate from the splash.
class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.text = 'MindMesh', this.logoSize = 34, this.spacing = 12});

  final String text;
  final double logoSize;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: scheme.primary,
        ) ??
        TextStyle(color: scheme.primary, fontWeight: FontWeight.w700);

    // Make logo bigger and responsive based on width and AppBar height.
    final width = MediaQuery.of(context).size.width;
    final toolbarHeight = Theme.of(context).appBarTheme.toolbarHeight ?? kToolbarHeight;
    final scale = width < 380
        ? 0.95
        : width < 600
            ? 1.05
            : width < 1024
                ? 1.15
                : 1.25;
    final computedSize = (logoSize * scale).clamp(30.0, toolbarHeight - 12);
    final actualSize = (computedSize as num).toDouble();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Hero(
          tag: 'brand-logo',
          child: Image.asset(
            'logo.png',
            height: actualSize,
            width: actualSize,
          ),
        ),
        SizedBox(width: spacing),
        Text(text, style: style),
      ],
    );
  }
}
import 'package:flutter/material.dart';

/// A simple vector logo for MindMesh that draws a stylized
/// network of nodes with connecting lines, using the app's
/// vibrant blue/teal color palette.
class LogoWidget extends StatefulWidget {
  const LogoWidget({super.key, this.size = 160, this.animate = true});

  final double size;
  final bool animate;

  @override
  State<LogoWidget> createState() => _LogoWidgetState();
}

class _LogoWidgetState extends State<LogoWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _pulse = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    if (widget.animate) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final child = CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(
        nodeColor: const Color(0xFF00BFA5), // accent teal
        linkColor: const Color(0xFF1976D2), // primary blue
      ),
    );
    if (!widget.animate) return child;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final scale = 0.96 + 0.08 * _pulse.value;
        return Transform.scale(scale: scale, child: child);
      },
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.nodeColor, required this.linkColor});
  final Color nodeColor;
  final Color linkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h * 0.55);
    final radius = w * 0.45;

    // Gradient halo
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [linkColor.withValues(alpha: 0.20), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, halo);

    // Build a set of points in a stylized brain/head shape.
    final points = <Offset>[];
    for (var ring = 0; ring <= 8; ring++) {
      final r = radius * (0.15 + ring / 10);
      final count = 6 + ring * 2;
      for (var i = 0; i < count; i++) {
        final a = (i / count) * 3.14159 * 2.0;
        var x = center.dx + r * 0.95 * MathUtils.cos(a);
        var y = center.dy + r * 0.75 * MathUtils.sin(a);
        // Taper bottom to create head-like silhouette.
        final t = (y - center.dy) / radius;
        x += (t > 0) ? t * 8.0 : -t * 4.0;
        points.add(Offset(x, y));
      }
    }

    // Connect neighbor points to form a mesh.
    final linkPaint = Paint()
      ..color = linkColor.withValues(alpha: 0.8)
      ..strokeWidth = 1.5;
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      for (var j = i + 1; j < points.length; j++) {
        final b = points[j];
        final d2 = (a.dx - b.dx) * (a.dx - b.dx) + (a.dy - b.dy) * (a.dy - b.dy);
        if (d2 < (w * 0.08) * (w * 0.08)) {
          canvas.drawLine(a, b, linkPaint);
        }
      }
    }

    // Draw nodes on top.
    final nodePaint = Paint()..color = nodeColor;
    for (final p in points) {
      canvas.drawCircle(p, 2.4, nodePaint);
    }

    // Crown nodes at the top in brighter teal.
    final crownPaint = Paint()..color = nodeColor.withValues(alpha: 0.9);
    for (var i = 0; i < 7; i++) {
      final x = center.dx + (i - 3) * 6.0;
      final y = center.dy - radius * 0.95 - (i % 2) * 6.0;
      canvas.drawCircle(Offset(x, y), 3.8, crownPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) => false;
}

/// Utility for trig without importing dart:math to keep painter minimal.
class MathUtils {
  static double cos(double a) => _cos(a);
  static double sin(double a) => _sin(a);

  static double _cos(double a) {
    // Taylor approx for small footprint; sufficient for logo drawing.
    final a2 = a * a;
    final a4 = a2 * a2;
    final a6 = a4 * a2;
    return 1 - a2 / 2 + a4 / 24 - a6 / 720;
  }

  static double _sin(double a) {
    final a2 = a * a;
    final a3 = a2 * a;
    final a5 = a3 * a2;
    final a7 = a5 * a2;
    return a - a3 / 6 + a5 / 120 - a7 / 5040;
  }
}
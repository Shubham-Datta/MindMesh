import 'package:flutter/material.dart';
import '../models/knowledge_graph.dart';

class GraphPainter extends CustomPainter {
  GraphPainter({required this.graph, required this.positions, required this.radius});

  final KnowledgeGraph graph;
  final Map<String, Offset> positions;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..color = Colors.grey.shade500
      ..strokeWidth = 1.0;

    // Edges
    for (final e in graph.entries.values) {
      final fromPos = positions[e.id];
      if (fromPos == null) continue;
      for (final n in e.links) {
        final toPos = positions[n];
        if (toPos == null) continue;
        canvas.drawLine(fromPos, toPos, edgePaint);
      }
    }

    // Nodes
    for (final e in graph.entries.values) {
      final p = positions[e.id];
      if (p == null) continue;
      final tagCount = e.tags.length;
      final color = _colorForTags(tagCount);
      final fill = Paint()..color = color;
      canvas.drawCircle(p, radius, fill);

      // Text label
      final tp = TextPainter(
        text: TextSpan(
          text: e.title.isEmpty ? 'Untitled' : e.title,
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout(maxWidth: radius * 2);
      tp.paint(canvas, Offset(p.dx - tp.width / 2, p.dy - tp.height / 2));
    }
  }

  Color _colorForTags(int count) {
    // Gradient from blue (few tags) to purple/red (many tags)
    if (count <= 1) return Colors.blue.shade600;
    if (count <= 3) return Colors.purple.shade600;
    return Colors.red.shade600;
  }

  @override
  bool shouldRepaint(covariant GraphPainter oldDelegate) {
    return oldDelegate.graph != graph || oldDelegate.positions != positions || oldDelegate.radius != radius;
  }
}
import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/brand.dart';
import '../widgets/graph_painter.dart';
import '../widgets/db_status.dart';
import 'edit_screen.dart';

class GraphScreen extends StatefulWidget {
  const GraphScreen({super.key});

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  Map<String, Offset> _positions = const {};
  final double _radius = 18.0;

  @override
  Widget build(BuildContext context) {
    final app = GraphProvider.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const BrandTitle(text: 'Graph'),
        actions: const [DbStatusIndicator()],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (app.graph.entries.isEmpty) {
            return const Center(child: Text('Empty graph. Add entries to visualize.'));
          }
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          _positions = app.algo.computeLayout(app.graph, size);
          return InteractiveViewer(
            minScale: 0.5,
            maxScale: 3.0,
            child: GestureDetector(
              onTapUp: (d) {
                final id = _hitTest(d.localPosition);
                if (id != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => EditScreen(entryId: id)),
                  );
                }
              },
              child: CustomPaint(
                size: size,
                painter: GraphPainter(graph: app.graph, positions: _positions, radius: _radius),
              ),
            ),
          );
        },
      ),
    );
  }

  String? _hitTest(Offset p) {
    for (final id in _positions.keys) {
      final c = _positions[id]!;
      final d2 = (p.dx - c.dx) * (p.dx - c.dx) + (p.dy - c.dy) * (p.dy - c.dy);
      if (d2 <= _radius * _radius) return id;
    }
    return null;
  }
}
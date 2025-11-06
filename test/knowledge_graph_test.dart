import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/models/entry.dart';
import 'package:mindmesh/models/knowledge_graph.dart';
import 'package:mindmesh/services/graph_algo_service.dart';

void main() {
  group('KnowledgeGraph linking & cycles', () {
    test('prevents circular links via DFS detection', () {
      final g = KnowledgeGraph();
      final algo = GraphAlgoService();
      final a = Entry(id: 'A', title: 'A', content: '');
      final b = Entry(id: 'B', title: 'B', content: '');
      final c = Entry(id: 'C', title: 'C', content: '');
      g.addEntry(a);
      g.addEntry(b);
      g.addEntry(c);
      expect(g.link('A', 'B'), isTrue);
      expect(g.link('B', 'C'), isTrue);
      // Attempt C->A would create cycle A->B->C->A
      expect(algo.hasCycle(g, 'C', 'A'), isTrue);
      // We do not perform the link when a cycle is detected (app logic),
      // so we simply verify detection here rather than mutating the graph.
    });

    test('prevents duplicate links and self-links', () {
      final g = KnowledgeGraph();
      final a = Entry(id: 'A', title: 'A', content: '');
      final b = Entry(id: 'B', title: 'B', content: '');
      g.addEntry(a);
      g.addEntry(b);
      expect(g.link('A', 'B'), isTrue);
      // Duplicate link
      expect(g.link('A', 'B'), isFalse);
      // Self link
      expect(g.link('A', 'A'), isFalse);
      expect(g.neighbors('A'), equals(['B']));
    });
  });
}
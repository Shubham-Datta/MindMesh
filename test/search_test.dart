import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/models/entry.dart';
import 'package:mindmesh/models/knowledge_graph.dart';
import 'package:mindmesh/services/graph_algo_service.dart';

void main() {
  group('Search and suggestions', () {
    test('Levenshtein scoring favors closer matches', () {
      final g = KnowledgeGraph();
      final algo = GraphAlgoService();
      final e1 = Entry(id: '1', title: 'Hello world', content: 'greetings');
      final e2 = Entry(id: '2', title: 'Goodbye', content: 'farewell');
      g.addEntry(e1);
      g.addEntry(e2);
      final s1 = algo.score('Hello', e1, graph: g);
      final s2 = algo.score('Hello', e2, graph: g);
      expect(s1, greaterThan(s2));
    });

    test('BFS suggestions within depth', () {
      final g = KnowledgeGraph();
      final algo = GraphAlgoService();
      final a = Entry(id: 'A', title: 'A', content: '');
      final b = Entry(id: 'B', title: 'B', content: '');
      final c = Entry(id: 'C', title: 'C', content: '');
      g.addEntry(a);
      g.addEntry(b);
      g.addEntry(c);
      g.link('A', 'B');
      g.link('B', 'C');
      final res = algo.bfsSuggestions(g, 'A', 2);
      expect(res, contains('B'));
      expect(res, contains('C'));
    });
  });
}
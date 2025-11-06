import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/models/entry.dart';
import 'package:mindmesh/models/knowledge_graph.dart';

void main() {
  test('Deleting an entry removes inbound links and the entry itself', () {
    final g = KnowledgeGraph();

    final a = Entry(id: 'A', title: 'A', content: '');
    final b = Entry(id: 'B', title: 'B', content: '');
    final c = Entry(id: 'C', title: 'C', content: '');

    expect(g.addEntry(a), true);
    expect(g.addEntry(b), true);
    expect(g.addEntry(c), true);

    expect(g.link('A', 'B'), true);
    expect(g.link('C', 'B'), true);
    expect(g.link('B', 'C'), true);

    expect(g.entries['A']!.links.contains('B'), true);
    expect(g.entries['C']!.links.contains('B'), true);
    expect(g.entries['B']!.links.contains('C'), true);

    expect(g.deleteEntry('B'), true);
    expect(g.entries.containsKey('B'), false);
    expect(g.entries['A']!.links.contains('B'), false);
    expect(g.entries['C']!.links.contains('B'), false);
    // C is still linked appropriately; outbound links from B are gone because B was removed.
    expect(g.entries['A']!.links.contains('C'), false);
  });
}
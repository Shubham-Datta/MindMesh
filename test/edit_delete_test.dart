import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/models/entry.dart';
import 'package:mindmesh/models/knowledge_graph.dart';
import 'package:mindmesh/main.dart';
import 'package:mindmesh/screens/edit_screen.dart';

void main() {
  testWidgets('EditScreen delete confirms and removes entry with cascade', (tester) async {
    final appState = AppState();
    appState.graph = KnowledgeGraph();
    final a = Entry(id: 'A', title: 'A', content: '');
    final b = Entry(id: 'B', title: 'B', content: '');
    appState.graph.addEntry(a);
    appState.graph.addEntry(b);
    appState.graph.link('A', 'B');

    // Sanity check: entry B exists before UI build
    expect(appState.graph.entries['B'], isNotNull);

    await tester.pumpWidget(
      GraphProvider(
        notifier: appState,
        child: const MaterialApp(
          home: EditScreen(entryId: 'B'),
        ),
      ),
    );

    expect(find.byTooltip('Delete Entry'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete Entry'));
    await tester.pump();
    expect(find.text('Delete Entry?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pump();

    expect(appState.graph.entries.containsKey('B'), isFalse);
    expect(appState.graph.entries['A']!.links.contains('B'), isFalse);
  });
}
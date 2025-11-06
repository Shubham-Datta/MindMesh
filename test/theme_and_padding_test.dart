import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/main.dart';
import 'package:mindmesh/models/entry.dart';
import 'package:mindmesh/widgets/entry_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Theme has consistent padding and rounded corners', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    final m = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final theme = m.theme!;

    final margin = theme.cardTheme.margin as EdgeInsets?;
    expect(margin, const EdgeInsets.symmetric(horizontal: 16, vertical: 16));

    final shape = theme.cardTheme.shape as RoundedRectangleBorder?;
    expect(shape!.borderRadius, BorderRadius.circular(12));

    final contentPadding = theme.inputDecorationTheme.contentPadding as EdgeInsets?;
    expect(contentPadding, const EdgeInsets.symmetric(horizontal: 14, vertical: 12));
  });

  testWidgets('EntryCard uses consistent inner padding and has tap surface', (tester) async {
    final entry = Entry(id: 'x', title: 'Test', content: 'Body');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryCard(entry: entry, onTap: () {}),
        ),
      ),
    );
    await tester.pump();

    final paddings = tester.widgetList<Padding>(find.descendant(
      of: find.byType(EntryCard),
      matching: find.byType(Padding),
    )).toList();
    expect(paddings.any((p) => p.padding == const EdgeInsets.all(16)), isTrue);
    expect(find.byType(InkWell), findsOneWidget);
  });
}
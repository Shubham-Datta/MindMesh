import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/main.dart';
import 'package:mindmesh/widgets/db_status.dart';
import 'package:mindmesh/screens/home_screen.dart';
import 'package:mindmesh/screens/search_screen.dart';
import 'package:mindmesh/screens/graph_screen.dart';
import 'package:mindmesh/screens/backup_screen.dart';

void main() {
  // Use standard test binding so this runs with `flutter test` without device prompts.
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('DbStatusIndicator is present across top screens', (tester) async {
    final appState = AppState();
    appState.isLoading = false; // Skip splash for direct screen tests

    Future<void> pumpScreen(Widget screen) async {
      await tester.pumpWidget(
        GraphProvider(
          notifier: appState,
          child: MaterialApp(home: screen),
        ),
      );
      await tester.pumpAndSettle();
    }

    // Home
    await pumpScreen(HomeScreen(
      onSearchTap: () {},
      onToggleTheme: appState.toggleTheme,
    ));
    expect(find.byType(DbStatusIndicator), findsOneWidget);

    // Search
    await pumpScreen(const SearchScreen());
    expect(find.byType(DbStatusIndicator), findsOneWidget);

    // Graph
    await pumpScreen(const GraphScreen());
    expect(find.byType(DbStatusIndicator), findsOneWidget);

    // Backup
    await pumpScreen(const BackupScreen());
    expect(find.byType(DbStatusIndicator), findsOneWidget);
  });
}
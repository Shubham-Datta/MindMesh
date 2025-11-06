import 'dart:io';
import 'package:flutter/material.dart';
import 'models/entry.dart';
import 'models/knowledge_graph.dart';
import 'services/storage_service.dart';
import 'services/graph_algo_service.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/graph_screen.dart';
import 'screens/backup_screen.dart';
import 'widgets/logo.dart';
// import 'utils/constants.dart';

// Entry point defined below; placeholder removed to avoid duplicate.

class AppState extends ChangeNotifier {
  AppState()
      : storage = StorageService(),
        algo = GraphAlgoService(),
        graph = KnowledgeGraph();

  final StorageService storage;
  final GraphAlgoService algo;
  KnowledgeGraph graph;

  bool isLoading = true;
  bool isSaving = false;
  ThemeMode themeMode = ThemeMode.light;
  String dataDir = '';

  Future<void> initialize() async {
    try {
      final startedAt = DateTime.now();
      final dir = await storage.ensureDataDir();
      dataDir = dir.path;
      final loaded = await storage.loadGraph();
      graph = loaded;
      final savedTheme = await storage.loadThemeMode();
      if (savedTheme != null) themeMode = savedTheme;
      // Ensure splash is visible for a minimum duration for UX.
      const minSplash = Duration(milliseconds: 900);
      final elapsed = DateTime.now().difference(startedAt);
      if (elapsed < minSplash) {
        await Future<void>.delayed(minSplash - elapsed);
      }
      isLoading = false;
      notifyListeners();
      print('[MindMesh][Init] Loaded ${graph.entries.length} entries from $dataDir');
    } catch (e) {
      isLoading = false;
      notifyListeners();
      print('[MindMesh][Init][Error] $e');
    }
  }

  Future<void> toggleTheme() async {
    themeMode = themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      await storage.saveThemeMode(themeMode);
    } catch (e) {
      print('[MindMesh][Theme][Error] $e');
    }
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<Entry> createEntry({String title = '', String content = ''}) async {
    final id = _newId();
    final entry = Entry(id: id, title: title, content: content);
    graph.addEntry(entry);
    notifyListeners();
    await _persist();
    return entry;
  }

  Future<bool> updateEntry(String id,
      {String? title, String? content, List<String>? tags}) async {
    try {
      final ok = graph.updateEntry(id, title: title, content: content, tags: tags);
      if (!ok) return false;
      notifyListeners();
      await _persist();
      return true;
    } catch (e) {
      print('[MindMesh][Update][Error] $e');
      return false;
    }
  }

  Future<bool> deleteEntry(String id) async {
    final ok = graph.deleteEntry(id);
    if (!ok) return false;
    notifyListeners();
    await _persist();
    return true;
  }

  Future<bool> linkEntries(String fromId, String toId) async {
    try {
      final hasCycle = algo.hasCycle(graph, fromId, toId);
      if (hasCycle) {
        return false; // caller shows error dialog
      }
      final ok = graph.link(fromId, toId);
      if (!ok) return false;
      notifyListeners();
      await _persist();
      return true;
    } catch (e) {
      print('[MindMesh][Link][Error] $e');
      return false;
    }
  }

  Future<bool> unlinkEntries(String fromId, String toId) async {
    final ok = graph.unlink(fromId, toId);
    if (!ok) return false;
    notifyListeners();
    await _persist();
    return true;
  }

  Future<void> export() async {
    try {
      await storage.exportGraph(graph);
      print('[MindMesh][Export] Export complete');
    } catch (e) {
      print('[MindMesh][Export][Error] $e');
      rethrow;
    }
  }

  Future<void> backup() async {
    try {
      await storage.createBackup(graph);
      print('[MindMesh][Backup] Backup created');
    } catch (e) {
      print('[MindMesh][Backup][Error] $e');
    }
  }

  Future<void> restoreFromBackup(File file) async {
    try {
      final restored = await storage.loadGraphFromFile(file);
      graph = storage.mergePreferNewer(graph, restored);
      notifyListeners();
      await _persist();
      print('[MindMesh][Restore] Restore merged from ${file.path}');
    } catch (e) {
      print('[MindMesh][Restore][Error] $e');
      rethrow;
    }
  }

  Future<void> _persist() async {
    isSaving = true;
    try {
      await storage.saveGraph(graph);
    } finally {
      isSaving = false;
      print('[MindMesh][Persist] Saved ${graph.entries.length} entries');
    }
  }
}

class GraphProvider extends InheritedNotifier<AppState> {
  const GraphProvider({super.key, required AppState notifier, required Widget child})
      : super(notifier: notifier, child: child);

  static AppState of(BuildContext context, {bool listen = true}) {
    final provider = listen
        ? context.dependOnInheritedWidgetOfExactType<GraphProvider>()
        : context.getElementForInheritedWidgetOfExactType<GraphProvider>()?.widget
            as GraphProvider?;
    return (provider?.notifier)!;
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final AppState appState;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appState = AppState();
    appState.initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      appState.backup();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GraphProvider(
      notifier: appState,
      child: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'MindMesh',
            themeMode: appState.themeMode,
            theme: _vibrantTheme(brightness: Brightness.light),
            darkTheme: _vibrantTheme(brightness: Brightness.dark),
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: appState.isLoading
                  ? const _SplashScaffold(key: ValueKey('splash'))
                  : _buildHome(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHome() {
    final screens = [
      HomeScreen(onSearchTap: () => _openSearch(), onToggleTheme: () => appState.toggleTheme()),
      const SearchScreen(),
      const GraphScreen(),
      const BackupScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list), label: 'Entries'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.graphic_eq), label: 'Graph'),
          NavigationDestination(icon: Icon(Icons.backup), label: 'Backup'),
        ],
        onDestinationSelected: (i) => setState(() => _index = i),
      ),
    );
  }

  void _openSearch() {
    showSearch(context: context, delegate: MindMeshSearchDelegate(GraphProvider.of(context)));
  }

  ThemeData _vibrantTheme({required Brightness brightness}) {
    const primaryBlue = Color(0xFF1976D2);
    const accentTeal = Color(0xFF00BFA5);
    const coral = Color(0xFFFF6F61);
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryBlue,
      brightness: brightness,
    ).copyWith(secondary: accentTeal, tertiary: coral);
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      progressIndicatorTheme: const ProgressIndicatorThemeData(),
    );
    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: scheme.primary,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerHighest,
        elevation: 2,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: scheme.secondaryContainer,
        selectedColor: scheme.secondary,
        labelStyle: TextStyle(color: scheme.onSecondaryContainer),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.pressed)) {
              return scheme.secondaryContainer.withValues(alpha: 0.30);
            }
            if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) {
              return scheme.secondaryContainer.withValues(alpha: 0.20);
            }
            return null;
          }),
          padding: WidgetStateProperty.all(const EdgeInsets.all(8)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          elevation: WidgetStateProperty.resolveWith<double?>((states) {
            if (states.contains(WidgetState.pressed)) return 3;
            if (states.contains(WidgetState.hovered)) return 2;
            return 1;
          }),
          padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: base.textTheme.copyWith(
        titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.2),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.3),
      ),
      floatingActionButtonTheme:
          FloatingActionButtonThemeData(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            hoverElevation: 4,
            focusElevation: 4,
            highlightElevation: 6,
          ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: scheme.secondaryContainer,
        labelTextStyle: WidgetStateProperty.all(TextStyle(color: scheme.onSurface)),
      ),
    );
  }
}


void main() {
  runApp(const MyApp());
}

/// Separate splash scaffold to work with AnimatedSwitcher keys and Hero.
class _SplashScaffold extends StatelessWidget {
  const _SplashScaffold({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryBlue = Color(0xFF1976D2);
    const accentTeal = Color(0xFF00BFA5);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [primaryBlue, accentTeal],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Hero(tag: 'brand-logo', child: LogoWidget()),
              SizedBox(height: 20),
              CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}

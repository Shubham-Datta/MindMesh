import 'package:flutter/material.dart';
import '../widgets/entry_card.dart';
import '../widgets/brand.dart';
import '../widgets/db_status.dart';
import '../main.dart';
import 'edit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onSearchTap, required this.onToggleTheme});

  final VoidCallback onSearchTap;
  final VoidCallback onToggleTheme;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  late List<String> _ids;

  @override
  void initState() {
    super.initState();
    final app = GraphProvider.of(context, listen: false);
    _ids = app.graph.entries.keys.toList();
  }

  @override
  Widget build(BuildContext context) {
    final app = GraphProvider.of(context);
    final entries = app.graph.entries;
    return Scaffold(
      appBar: AppBar(
        title: const BrandTitle(),
        actions: [
          const DbStatusIndicator(),
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: widget.onSearchTap,
          ),
          IconButton(
            tooltip: 'Toggle Theme',
            icon: const Icon(Icons.brightness_6),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (app.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (entries.isEmpty) {
            return const Center(
              child: Text('No entries yet. Tap + to add your first note.'),
            );
          }
          return AnimatedList(
            key: _listKey,
            initialItemCount: _ids.length,
            itemBuilder: (context, index, animation) {
              final id = _ids[index];
              final e = entries[id]!;
              return SizeTransition(
                sizeFactor: animation,
                child: EntryCard(
                  entry: e,
                  onTap: () => _openEdit(e.id),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add Entry',
        onPressed: () async {
          try {
            final app = GraphProvider.of(context, listen: false);
            final e = await app.createEntry();
            _insertAnimated(e.id);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Entry created')),
            );
            await _openEdit(e.id);
          } catch (e) {
            _showError('Failed to create entry: $e');
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  void _insertAnimated(String id) {
    _ids.insert(0, id);
    _listKey.currentState?.insertItem(0);
  }

  Future<void> _openEdit(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EditScreen(entryId: id)),
    );
    final app = GraphProvider.of(context, listen: false);
    final exists = app.graph.entries.containsKey(id);
    if (!exists) {
      _removeAnimated(id);
    } else {
      setState(() {}); // Refresh list after possible changes
    }
  }

  void _removeAnimated(String id) {
    final index = _ids.indexOf(id);
    if (index < 0) return;
    _ids.removeAt(index);
    _listKey.currentState?.removeItem(
      index,
      (context, animation) => SizeTransition(
        sizeFactor: animation,
        child: const SizedBox.shrink(),
      ),
    );
  }

  void _showError(String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }
}
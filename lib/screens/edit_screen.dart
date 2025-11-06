import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/brand.dart';
import '../utils/extensions.dart';

class EditScreen extends StatefulWidget {
  const EditScreen({super.key, required this.entryId});
  final String entryId;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late TextEditingController _title;
  late TextEditingController _content;
  late TextEditingController _tags;
  late TextEditingController _linkSearch;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _content = TextEditingController();
    _tags = TextEditingController();
    _linkSearch = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final app = GraphProvider.of(context, listen: false);
    final e = app.graph.entries[widget.entryId]!;
    _title.text = e.title;
    _content.text = e.content;
    _tags.text = e.tags.join(', ');
    _initialized = true;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _tags.dispose();
    _linkSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = GraphProvider.of(context, listen: false);
    // Debug: check graph state during tests
    // ignore: avoid_print
    print('[EditScreen][Build] entryCount=${app.graph.entryCount} keys=${app.graph.entries.keys} target=${widget.entryId}');
    final e = app.graph.entries[widget.entryId]!;
    final allEntries = app.graph.entries.values.where((x) => x.id != e.id).toList();
    final searchTerm = _linkSearch.text.trim().toLowerCase();
    final filtered = searchTerm.isEmpty
        ? allEntries
        : allEntries
            .where((x) => x.title.toLowerCase().contains(searchTerm) || x.content.toLowerCase().contains(searchTerm))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const BrandTitle(text: 'Edit Entry'),
        actions: [
          IconButton(
            tooltip: 'Save',
            icon: const Icon(Icons.save),
            onPressed: () async {
              final t = _title.text.trim();
              final c = _content.text;
              final tags = _tags.text.commaSeparatedToList();
              final ok = await app.updateEntry(e.id, title: t, content: c, tags: tags);
              if (!ok) {
                _showError('Title must be unique among entries.');
                return;
              }
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
              Navigator.pop(context);
            },
          ),
          IconButton(
            tooltip: 'Delete Entry',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete Entry?'),
                  content: const Text(
                      'This will remove the entry and cascade-remove links pointing to it.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (confirmed != true) return;
              final ok = await app.deleteEntry(e.id);
              if (!ok) {
                _showError('Failed to delete entry.');
                return;
              }
              if (!mounted) return;
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Entry deleted')));
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _content,
              decoration: const InputDecoration(labelText: 'Content'),
              maxLines: 8,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tags,
              decoration: const InputDecoration(labelText: 'Tags (comma-separated)'),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Text('Links', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                LongPressDraggable<String>(
                  data: e.id,
                  feedback: Material(
                    color: Colors.transparent,
                    child: Chip(label: Text('Link from ${e.title.isEmpty ? 'Untitled' : e.title}')),
                  ),
                  child: const Text('Drag this entry to link'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: e.links
                  .map((lid) => Chip(
                        label: Text(app.graph.entries[lid]?.title.isNotEmpty == true
                            ? app.graph.entries[lid]!.title
                            : 'Untitled'),
                        onDeleted: () async {
                          await app.unlinkEntries(e.id, lid);
                          setState(() {});
                        },
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _linkSearch,
              decoration: InputDecoration(
                labelText: 'Search entries to link',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _linkSearch.clear();
                    setState(() {});
                  },
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            DragTarget<String>(
              builder: (context, candidateData, rejectedData) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.blueAccent),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(candidateData.isEmpty
                      ? 'Drag an entry here to create a link'
                      : 'Release to link ${candidateData.first}'),
                );
              },
              onAcceptWithDetails: (details) async {
                final fromId = details.data;
                await _link(app, fromId, e.id);
              },
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              itemBuilder: (context, i) {
                final item = filtered[i];
                return ListTile(
                  title: Text(item.title.isEmpty ? 'Untitled' : item.title),
                  subtitle: Text(item.snippet),
                  trailing: IconButton(
                    icon: const Icon(Icons.link),
                    onPressed: () async {
                      await _link(app, e.id, item.id);
                    },
                  ),
                  leading: LongPressDraggable<String>(
                    data: item.id,
                    feedback: Material(color: Colors.transparent, child: Chip(label: Text(item.title))),
                    child: const Icon(Icons.drag_indicator),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _link(AppState app, String fromId, String toId) async {
    if (fromId == toId) {
      _showError('Cannot link an entry to itself.');
      return;
    }
    final ok = await app.linkEntries(fromId, toId);
    if (!ok) {
      _showError('Link would create a cycle or already exists.');
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link added')));
    setState(() {});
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
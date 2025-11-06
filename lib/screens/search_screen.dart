import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/brand.dart';
import '../widgets/db_status.dart';
import '../models/entry.dart';
import 'edit_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String? _tagFilter;
  int _depth = 2;

  @override
  Widget build(BuildContext context) {
    final app = GraphProvider.of(context);
    final tags = _collectTags(app);
    return Scaffold(
      appBar: AppBar(
        title: const BrandTitle(text: 'Search'),
        actions: [
          const DbStatusIndicator(),
          IconButton(
            tooltip: 'Open Search',
            icon: const Icon(Icons.search),
            onPressed: () => _openSearch(app),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    decoration: const InputDecoration(labelText: 'Filter by tag'),
                    items: [
                      const DropdownMenuItem<String?>(child: Text('None')),
                      ...tags.map((t) => DropdownMenuItem<String?>(value: t, child: Text(t)))
                    ],
                    onChanged: (v) => setState(() => _tagFilter = v),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Link depth'),
                      Slider(
                        value: _depth.toDouble(),
                        label: '$_depth',
                        max: 5,
                        divisions: 5,
                        onChanged: (v) => setState(() => _depth = v.toInt()),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.search),
              label: const Text('Start Search'),
              onPressed: () => _openSearch(app),
            ),
            const SizedBox(height: 24),
            const Text('Tip: Use the search icon in Home too.'),
          ],
        ),
      ),
    );
  }

  List<String> _collectTags(AppState app) {
    final s = <String>{};
    for (final e in app.graph.entries.values) {
      for (final t in e.tags) {
        if (t.trim().isNotEmpty) s.add(t.trim());
      }
    }
    final list = s.toList();
    list.sort();
    return list;
  }

  void _openSearch(AppState app) {
    showSearch(
      context: context,
      delegate: MindMeshSearchDelegate(app, tagFilter: _tagFilter, linkDepth: _depth),
    );
  }
}

class MindMeshSearchDelegate extends SearchDelegate<void> {
  MindMeshSearchDelegate(this.app, {this.tagFilter, this.linkDepth = 2});

  final AppState app;
  final String? tagFilter;
  final int linkDepth;

  List<_SearchItem> _results = const [];
  bool _paginate = false;
  int _pageSize = 100;

  @override
  String get searchFieldLabel => 'Search entries';

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        tooltip: 'Clear',
        onPressed: () {
          query = '';
          _results = const [];
          showSuggestions(context);
        },
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    final algo = app.algo;
    final tagSet = tagFilter?.toLowerCase();

    final items = <_SearchItem>[];
    for (final e in app.graph.entries.values) {
      final score = algo.score(query, e,
          tagFilter: tagSet == null ? null : {tagSet}, proximityBoostDepth: linkDepth, graph: app.graph);
      if (score > 0) {
        items.add(_SearchItem(entry: e, score: score));
      }
    }
    items.sort((a, b) => b.score.compareTo(a.score));
    _paginate = items.length > _pageSize;
    _results = items;

    return _buildList(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Text('Type to search. Suggestions will appear here.'),
    );
  }

  Widget _buildList(BuildContext context) {
    final displayCount = _paginate ? _pageSize : _results.length;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: 1.0,
      child: ListView.builder(
        itemCount: displayCount + (_paginate ? 1 : 0),
        itemBuilder: (context, index) {
          if (_paginate && index == displayCount) {
            return ListTile(
              title: const Text('Load more'),
              trailing: const Icon(Icons.more_horiz),
              onTap: () => _loadMore(context),
            );
          }
          final item = _results[index];
          return ListTile(
            title: Text(item.entry.title.isEmpty ? 'Untitled' : item.entry.title),
            subtitle: Text('Match: ${(item.score * 100).toStringAsFixed(0)}%'),
            onTap: () {
              close(context, null);
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => EditScreen(entryId: item.entry.id)),
              );
            },
          );
        },
      ),
    );
  }

  void _loadMore(BuildContext context) {
    _pageSize += 100;
    // Trigger rebuild via SearchDelegate API
    showResults(context);
  }
}

class _SearchItem {
  const _SearchItem({required this.entry, required this.score});
  final Entry entry;
  final double score;
}
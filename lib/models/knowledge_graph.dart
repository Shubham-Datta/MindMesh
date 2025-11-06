import 'dart:convert';
import 'entry.dart';

class KnowledgeGraph {
  KnowledgeGraph({Map<String, Entry>? entries}) : entries = entries ?? <String, Entry>{};

  final Map<String, Entry> entries;

  Map<String, String> get titleIndex {
    final map = <String, String>{};
    for (final e in entries.values) {
      final t = e.title.trim();
      if (t.isNotEmpty && !map.containsKey(t)) {
        map[t] = e.id;
      }
    }
    return map;
  }

  bool addEntry(Entry entry) {
    if (entries.containsKey(entry.id)) return false;
    final t = entry.title.trim();
    if (t.isNotEmpty && titleIndex.containsKey(t)) return false;
    entries[entry.id] = entry;
    return true;
  }

  bool updateEntry(String id, {String? title, String? content, List<String>? tags}) {
    final existing = entries[id];
    if (existing == null) return false;
    final newTitle = title ?? existing.title;
    final trimmed = newTitle.trim();
    if (trimmed.isNotEmpty) {
      final idx = titleIndex;
      final otherId = idx[trimmed];
      if (otherId != null && otherId != id) {
        return false; // title already used by another entry
      }
    }
    existing.title = newTitle;
    if (content != null) existing.content = content;
    if (tags != null) existing.tags = tags;
    return true;
  }

  bool deleteEntry(String id) {
    if (!entries.containsKey(id)) return false;
    entries.remove(id);
    // Remove links pointing to this id
    for (final e in entries.values) {
      e.links.removeWhere((l) => l == id);
    }
    return true;
  }

  bool link(String fromId, String toId) {
    if (fromId == toId) return false;
    final from = entries[fromId];
    final to = entries[toId];
    if (from == null || to == null) return false;
    if (from.links.contains(toId)) return false;
    from.links.add(toId);
    return true;
  }

  bool unlink(String fromId, String toId) {
    final from = entries[fromId];
    if (from == null) return false;
    return from.links.remove(toId);
  }

  List<String> neighbors(String id) => entries[id]?.links ?? const <String>[];

  int get totalLinks => entries.values.fold<int>(0, (sum, e) => sum + e.links.length);
  int get entryCount => entries.length;
  double get averageLinks => entryCount == 0 ? 0.0 : totalLinks / entryCount;

  Map<String, dynamic> toJson({DateTime? lastSavedAt}) {
    final map = <String, dynamic>{};
    final entriesJson = <String, dynamic>{};
    for (final e in entries.values) {
      entriesJson[e.id] = e.toJson();
    }
    map['entries'] = entriesJson;
    if (lastSavedAt != null) {
      map['meta'] = {
        'lastSavedAt': lastSavedAt.toIso8601String(),
      };
    }
    return map;
  }

  factory KnowledgeGraph.fromJson(Map<String, dynamic> json) {
    final map = <String, Entry>{};
    final entriesJson = (json['entries'] as Map?) ?? <String, dynamic>{};
    for (final key in entriesJson.keys) {
      final v = entriesJson[key];
      if (v is Map<String, dynamic>) {
        final e = Entry.fromJson(v);
        map[e.id] = e;
      } else if (v is Map) {
        final e = Entry.fromJson(v.cast<String, dynamic>());
        map[e.id] = e;
      }
    }
    return KnowledgeGraph(entries: map);
  }

  @override
  String toString() => jsonEncode(toJson());
}
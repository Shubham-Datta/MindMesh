import 'package:mongo_dart/mongo_dart.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/knowledge_graph.dart';
import '../models/entry.dart';
import '../utils/env.dart';

/// Thin MongoDB adapter used by StorageService when configured.
class MongoService {
  MongoService();

  Db? _db;
  DbCollection? _coll;

  bool get isConnected => _db != null && _coll != null;

  Future<bool> connect({String? overrideUri, String? dbName, String? collectionName}) async {
    if (kIsWeb) return false; // Not supported on web
    if (isConnected) return true;
    final uri = overrideUri ?? await Env.mongoUri();
    if (uri == null || uri.isEmpty) return false;
    final db = dbName ?? await Env.mongoDb();
    final coll = collectionName ?? await Env.mongoCollection();
    // Ensure a database is specified; if not, append db name.
    final normalizedUri = uri.endsWith('/') ? '$uri$db' : uri.contains('/') ? uri : '$uri/$db';
    final dbConn = await Db.create(normalizedUri);
    await dbConn.open();
    _db = dbConn;
    _coll = dbConn.collection(coll);
    return true;
  }

  Future<void> close() async {
    try {
      await _db?.close();
    } finally {
      _db = null;
      _coll = null;
    }
  }

  Future<KnowledgeGraph> loadGraph() async {
    if (!isConnected) {
      final ok = await connect();
      if (!ok) return KnowledgeGraph();
    }
    final docs = await _coll!.find().toList();
    final entries = <String, Entry>{};
    for (final d in docs) {
      final id = d['_id']?.toString();
      if (id == null) continue;
      final e = Entry(
        id: id,
        title: (d['title'] as String?) ?? '',
        content: (d['content'] as String?) ?? '',
        tags: (d['tags'] as List?)?.map((e) => e.toString()).toList() ?? <String>[],
        links: (d['links'] as List?)?.map((e) => e.toString()).toList() ?? <String>[],
      );
      entries[id] = e;
    }
    return KnowledgeGraph(entries: entries);
  }

  Future<void> saveGraph(KnowledgeGraph graph) async {
    if (!isConnected) {
      final ok = await connect();
      if (!ok) return;
    }
    final ids = graph.entries.keys.toList();
    // Upsert each entry
    for (final e in graph.entries.values) {
      final doc = {
        '_id': e.id,
        'title': e.title,
        'content': e.content,
        'tags': e.tags,
        'links': e.links,
      };
      await _coll!.replaceOne({'_id': e.id}, doc, upsert: true);
    }
    // Delete documents not present in current graph
    await _coll!.deleteMany({'_id': {r'$nin': ids}});
  }
}
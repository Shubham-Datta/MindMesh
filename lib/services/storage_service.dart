import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/knowledge_graph.dart';
import '../models/entry.dart';
import '../utils/constants.dart';
import 'mongo_service.dart';

class StorageService {
  StorageService();

  Directory? _dir;
  // Theme cache for web runtime.
  ThemeMode? _webTheme;
  MongoService? _mongo;

  bool get isMongoConnected => _mongo?.isConnected == true;

  Future<Directory> ensureDataDir() async {
    if (_dir != null) return _dir!;
    // On web, avoid touching real directories entirely.
    if (kIsWeb) {
      _dir = Directory('MindMeshWeb');
      return _dir!;
    }
    try {
      final base = Directory('${Directory.current.path}${Platform.pathSeparator}$kDataFolder');
      if (!await base.exists()) {
        await base.create(recursive: true);
      }
      _dir = base;
      return _dir!;
    } catch (e) {
      print('[MindMesh][Storage][Warn] Primary dir failed: $e');
      final temp = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}$kDataFolder');
      if (!await temp.exists()) {
        await temp.create(recursive: true);
      }
      _dir = temp;
      return _dir!;
    }
  }

  Future<File> _graphFile() async {
    final d = await ensureDataDir();
    return File('${d.path}${Platform.pathSeparator}$kGraphFile');
  }

  Future<File> _exportFile() async {
    final d = await ensureDataDir();
    return File('${d.path}${Platform.pathSeparator}$kExportFile');
  }

  Future<File> _themeFile() async {
    final d = await ensureDataDir();
    return File('${d.path}${Platform.pathSeparator}$kThemeFile');
  }

  Future<KnowledgeGraph> loadGraph() async {
    // Web runtime: use SharedPreferences for persistence across refresh.
    if (kIsWeb) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString('mindmesh_graph');
        if (raw == null) return KnowledgeGraph();
        final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
        return KnowledgeGraph.fromJson(jsonMap);
      } catch (e) {
        print('[MindMesh][Storage][Web][Error] loadGraph: $e');
        return KnowledgeGraph();
      }
    }
    // Non-web: prefer MongoDB when configured, else local file storage.
    try {
      _mongo ??= MongoService();
      final connected = await _mongo!.connect();
      if (connected) {
        final graph = await _mongo!.loadGraph();
        if (graph.entryCount > 0) return graph;
        // If DB is empty, fall back to file for initial import if present.
      }
    } catch (e) {
      print('[MindMesh][Storage][Mongo][Warn] Falling back to file: $e');
    }
    try {
      final f = await _graphFile();
      if (!await f.exists()) {
        print('[MindMesh][Storage] Graph file not found, starting empty');
        return KnowledgeGraph();
      }
      final raw = await f.readAsString();
      final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
      return KnowledgeGraph.fromJson(jsonMap);
    } catch (e) {
      print('[MindMesh][Storage][Error] loadGraph: $e');
      return KnowledgeGraph();
    }
  }

  Future<KnowledgeGraph> loadGraphFromFile(File file) async {
    final raw = await file.readAsString();
    final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
    return KnowledgeGraph.fromJson(jsonMap);
  }

  Future<void> saveGraph(KnowledgeGraph graph) async {
    if (kIsWeb) {
      final payload = graph.toJson(lastSavedAt: DateTime.now());
      final raw = const JsonEncoder.withIndent('  ').convert(payload);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('mindmesh_graph', raw);
      } catch (e) {
        print('[MindMesh][Storage][Web][Error] saveGraph: $e');
      }
      return;
    }
    try {
      _mongo ??= MongoService();
      final connected = await _mongo!.connect();
      if (connected) {
        await _mongo!.saveGraph(graph);
        return;
      }
    } catch (e) {
      print('[MindMesh][Storage][Mongo][Warn] saveGraph fallback to file: $e');
    }
    final f = await _graphFile();
    final payload = graph.toJson(lastSavedAt: DateTime.now());
    final raw = const JsonEncoder.withIndent('  ').convert(payload);
    await f.writeAsString(raw);
  }

  Future<File> exportGraph(KnowledgeGraph graph) async {
    if (kIsWeb) {
      throw UnsupportedError('Export is not supported on web runtime');
    }
    final f = await _exportFile();
    final payload = graph.toJson(lastSavedAt: DateTime.now());
    final raw = const JsonEncoder.withIndent('  ').convert(payload);
    await f.writeAsString(raw);
    return f;
  }

  Future<File> createBackup(KnowledgeGraph graph) async {
    if (kIsWeb) {
      throw UnsupportedError('Backups are not supported on web runtime');
    }
    final d = await ensureDataDir();
    final ts = _timestampString(DateTime.now());
    final f = File('${d.path}${Platform.pathSeparator}backup_$ts.json');
    final payload = graph.toJson(lastSavedAt: DateTime.now());
    final raw = const JsonEncoder.withIndent('  ').convert(payload);
    await f.writeAsString(raw);
    return f;
  }

  Future<List<File>> listBackups() async {
    if (kIsWeb) {
      return const <File>[];
    }
    final d = await ensureDataDir();
    final list = <File>[];
    await for (final ent in d.list()) {
      if (ent is File && ent.path.endsWith('.json') && ent.path.contains('backup_')) {
        list.add(ent);
      }
    }
    list.sort((a, b) => b.path.compareTo(a.path));
    return list;
  }

  Future<ThemeMode?> loadThemeMode() async {
    if (kIsWeb) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final m = prefs.getString('mindmesh_theme');
        if (m == null) return _webTheme;
        return m == 'dark' ? ThemeMode.dark : ThemeMode.light;
      } catch (e) {
        print('[MindMesh][Theme][Web][Error] loadTheme: $e');
        return _webTheme;
      }
    }
    try {
      final f = await _themeFile();
      if (!await f.exists()) return null;
      final raw = await f.readAsString();
      final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
      final m = (jsonMap['theme'] as String?) ?? 'light';
      return m == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (e) {
      print('[MindMesh][Theme][Error] loadTheme: $e');
      return null;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    if (kIsWeb) {
      _webTheme = mode;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('mindmesh_theme', mode == ThemeMode.dark ? 'dark' : 'light');
      } catch (e) {
        print('[MindMesh][Theme][Web][Error] saveTheme: $e');
      }
      return;
    }
    try {
      final f = await _themeFile();
      final raw = jsonEncode({'theme': mode == ThemeMode.dark ? 'dark' : 'light'});
      await f.writeAsString(raw);
    } catch (e) {
      print('[MindMesh][Theme][Error] saveTheme: $e');
    }
  }

  KnowledgeGraph mergePreferNewer(KnowledgeGraph base, KnowledgeGraph newer) {
    final merged = KnowledgeGraph(entries: Map<String, Entry>.from(base.entries));

    for (final e in newer.entries.values) {
      final existing = merged.entries[e.id];
      if (existing == null) {
        merged.entries[e.id] = e;
      } else {
        // Prefer newer core fields; union lists with dedup.
        existing.title = e.title.isNotEmpty ? e.title : existing.title;
        existing.content = e.content.isNotEmpty ? e.content : existing.content;
        final tags = {...existing.tags, ...e.tags}.toList();
        final links = {...existing.links, ...e.links}.toList();
        existing.tags = tags;
        existing.links = links;
      }
    }
    return merged;
  }

  String _timestampString(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}${two(dt.month)}${two(dt.day)}${two(dt.hour)}${two(dt.minute)}${two(dt.second)}';
  }
}
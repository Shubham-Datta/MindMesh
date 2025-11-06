import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/knowledge_graph.dart';
import '../models/entry.dart';

class GraphAlgoService {
  GraphAlgoService();

  bool hasCycle(KnowledgeGraph graph, String fromId, String toId) {
    if (fromId == toId) return true;
    // Check if toId can reach fromId -> adding from->to creates a cycle.
    final seen = <String>{};
    bool dfs(String id) {
      if (id == fromId) return true;
      if (seen.contains(id)) return false;
      seen.add(id);
      for (final n in graph.neighbors(id)) {
        if (dfs(n)) return true;
      }
      return false;
    }
    return dfs(toId);
  }

  List<String> bfsSuggestions(KnowledgeGraph graph, String originId, int depth) {
    final res = <String>[];
    final q = <String>[originId];
    final dist = <String, int>{originId: 0};
    final seen = <String>{originId};
    while (q.isNotEmpty) {
      final cur = q.removeAt(0);
      final d = dist[cur]!;
      if (d >= depth) continue;
      for (final n in graph.neighbors(cur)) {
        if (!seen.contains(n)) {
          seen.add(n);
          dist[n] = d + 1;
          q.add(n);
          if (n != originId) res.add(n);
        }
      }
    }
    return res;
  }

  int levenshtein(String a, String b) {
    final la = a.length;
    final lb = b.length;
    if (la == 0) return lb;
    if (lb == 0) return la;
    final dp = List<List<int>>.generate(la + 1, (_) => List<int>.filled(lb + 1, 0));
    for (int i = 0; i <= la; i++) dp[i][0] = i;
    for (int j = 0; j <= lb; j++) dp[0][j] = j;
    for (int i = 1; i <= la; i++) {
      for (int j = 1; j <= lb; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        dp[i][j] = [
          dp[i - 1][j] + 1,
          dp[i][j - 1] + 1,
          dp[i - 1][j - 1] + cost,
        ].reduce(math.min);
      }
    }
    return dp[la][lb];
  }

  double score(String query, Entry e, {Set<String>? tagFilter, int proximityBoostDepth = 2, KnowledgeGraph? graph}) {
    final q = query.toLowerCase();
    final title = e.title.toLowerCase();
    final content = e.content.toLowerCase();
    final lt = levenshtein(q, title);
    final lc = content.isEmpty ? q.length : levenshtein(q, content);
    final maxTitle = math.max(q.length, title.length);
    final maxContent = math.max(q.length, content.length);
    final titleScore = maxTitle == 0 ? 0.0 : (1.0 - lt / maxTitle);
    final contentScore = maxContent == 0 ? 0.0 : (1.0 - lc / maxContent) * 0.6;
    double tagBoost = 0.0;
    if (tagFilter != null && tagFilter.isNotEmpty) {
      final overlap = e.tags.where((t) => tagFilter.contains(t.toLowerCase())).length;
      tagBoost = overlap > 0 ? math.min(0.3, 0.1 * overlap) : 0.0;
    }
    double proximityBoost = 0.0;
    if (graph != null && proximityBoostDepth > 0) {
      final suggestions = bfsSuggestions(graph, e.id, proximityBoostDepth);
      if (suggestions.isNotEmpty) proximityBoost = 0.1; // lightweight boost
    }
    final s = titleScore + contentScore + tagBoost + proximityBoost;
    return math.max(0.0, math.min(1.0, s));
  }

  Map<String, Offset> computeLayout(KnowledgeGraph graph, Size size) {
    final ids = graph.entries.keys.toList();
    if (ids.isEmpty) return {};
    final rand = math.Random(42);
    final pos = <String, Offset>{
      for (final id in ids)
        id: Offset(
          rand.nextDouble() * size.width * 0.8 + size.width * 0.1,
          rand.nextDouble() * size.height * 0.8 + size.height * 0.1,
        )
    };

    const iterations = 100;
    const repulsion = 2000.0;
    const attraction = 0.005;
    const maxStep = 10.0;

    for (int it = 0; it < iterations; it++) {
      final forces = <String, Offset>{for (final id in ids) id: Offset.zero};

      // Node repulsion
      for (int i = 0; i < ids.length; i++) {
        for (int j = i + 1; j < ids.length; j++) {
          final a = ids[i];
          final b = ids[j];
          final pa = pos[a]!;
          final pb = pos[b]!;
          final dx = pa.dx - pb.dx;
          final dy = pa.dy - pb.dy;
          var dist2 = dx * dx + dy * dy;
          if (dist2 < 0.01) dist2 = 0.01;
          final force = repulsion / dist2;
          final fx = force * dx;
          final fy = force * dy;
          forces[a] = forces[a]! + Offset(fx, fy);
          forces[b] = forces[b]! - Offset(fx, fy);
        }
      }

      // Edge attraction
      for (final e in graph.entries.values) {
        for (final n in e.links) {
          if (!pos.containsKey(n)) continue;
          final pa = pos[e.id]!;
          final pb = pos[n]!;
          final dx = pb.dx - pa.dx;
          final dy = pb.dy - pa.dy;
          forces[e.id] = forces[e.id]! + Offset(dx * attraction, dy * attraction);
          forces[n] = forces[n]! - Offset(dx * attraction, dy * attraction);
        }
      }

      // Apply forces with clamping and boundaries
      for (final id in ids) {
        final p = pos[id]!;
        var f = forces[id]!;
        final len = f.distance;
        if (len > maxStep) {
          f = Offset(f.dx / len * maxStep, f.dy / len * maxStep);
        }
        var np = p + f;
        np = Offset(np.dx.clamp(0.0, size.width), np.dy.clamp(0.0, size.height));
        pos[id] = np;
      }
    }

    // Jitter to avoid overlap
    for (final id in ids) {
      pos[id] = pos[id]! + Offset((rand.nextDouble() - 0.5) * 2, (rand.nextDouble() - 0.5) * 2);
    }
    return pos;
  }
}
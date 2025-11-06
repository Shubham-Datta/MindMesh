import 'dart:io' show File, Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Lightweight environment loader.
///
/// Priority order:
/// 1) `--dart-define` values (e.g., MONGO_URI)
/// 2) `.env` file at project root during desktop development
/// 3) Platform environment variables (desktop)
class Env {
  /// Reads compile-time define or returns empty string.
  static const String mongoUriDefine = String.fromEnvironment('MONGO_URI');
  static const String mongoDbDefine = String.fromEnvironment('MONGO_DB');
  static const String mongoCollectionDefine = String.fromEnvironment('MONGO_COLLECTION');

  /// Attempt to get Mongo URI securely without hardcoding in source.
  static Future<String?> mongoUri() async {
    if (mongoUriDefine.isNotEmpty) return mongoUriDefine;
    if (kIsWeb) return null; // Direct DB connections are disabled for web
    // Try platform environment
    final envVal = Platform.environment['MONGO_URI'];
    if (envVal != null && envVal.isNotEmpty) return envVal;
    // Try reading local .env (development only)
    try {
      final f = File('.env');
      if (await f.exists()) {
        final lines = await f.readAsLines();
        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.startsWith('MONGO_URI=')) {
            return trimmed.substring('MONGO_URI='.length).trim();
          }
        }
      }
    } catch (_) {
      // Ignore errors; treat as not configured
    }
    return null;
  }

  /// Database name resolver with sane default.
  static Future<String> mongoDb() async {
    if (mongoDbDefine.isNotEmpty) return mongoDbDefine;
    final envVal = Platform.environment['MONGO_DB'];
    if (envVal != null && envVal.isNotEmpty) return envVal;
    try {
      final f = File('.env');
      if (await f.exists()) {
        final lines = await f.readAsLines();
        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.startsWith('MONGO_DB=')) {
            final v = trimmed.substring('MONGO_DB='.length).trim();
            if (v.isNotEmpty) return v;
          }
        }
      }
    } catch (_) {}
    return 'mindmesh';
  }

  /// Collection name resolver with sane default.
  static Future<String> mongoCollection() async {
    if (mongoCollectionDefine.isNotEmpty) return mongoCollectionDefine;
    final envVal = Platform.environment['MONGO_COLLECTION'];
    if (envVal != null && envVal.isNotEmpty) return envVal;
    try {
      final f = File('.env');
      if (await f.exists()) {
        final lines = await f.readAsLines();
        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.startsWith('MONGO_COLLECTION=')) {
            final v = trimmed.substring('MONGO_COLLECTION='.length).trim();
            if (v.isNotEmpty) return v;
          }
        }
      }
    } catch (_) {}
    return 'entries';
  }
}
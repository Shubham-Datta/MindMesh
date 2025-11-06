import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../widgets/brand.dart';
import '../widgets/db_status.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;
  List<File> _backups = const [];

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _loadBackups();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = GraphProvider.of(context);
    final stats = 'Entries: ${app.graph.entryCount}, Avg links: ${app.graph.averageLinks.toStringAsFixed(2)}';
    return Scaffold(
      appBar: AppBar(
        title: const BrandTitle(text: 'Backup & Export'),
        actions: const [DbStatusIndicator()],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Summary: $stats'),
            const SizedBox(height: 12),
            Row(
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Export JSON'),
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          try {
                            if (kIsWeb) {
                              await _exportWeb(app);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Export copied to clipboard')),
                              );
                            } else {
                              await app.export();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Exported to mindmesh_export.json')),
                              );
                            }
                          } catch (e) {
                            _showError('Export failed: $e');
                          } finally {
                            setState(() => _busy = false);
                          }
                        },
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.backup),
                  label: const Text('Create Backup'),
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          if (kIsWeb) {
                            setState(() => _busy = false);
                            _showError('Backups are not supported on web.');
                          } else {
                            await app.backup();
                            await _loadBackups();
                            setState(() => _busy = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context)
                                .showSnackBar(const SnackBar(content: Text('Backup created')));
                          }
                        },
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Backups:'),
            const SizedBox(height: 8),
            Expanded(
              child: _busy
                  ? const Center(child: CircularProgressIndicator())
                  : kIsWeb
                      ? const Center(
                          child: Text('Backups are not available on web runtime.'),
                        )
                      : ListView.builder(
                          itemCount: _backups.length,
                          itemBuilder: (context, i) {
                            final f = _backups[i];
                            return ListTile(
                              title: Text(f.uri.pathSegments.last),
                              subtitle: Text(f.path),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.restore),
                                    tooltip: 'Restore/Merge',
                                    onPressed: _busy
                                        ? null
                                        : () async {
                                            setState(() => _busy = true);
                                            try {
                                              await app.restoreFromBackup(f);
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Restored from ${f.uri.pathSegments.last}')),
                                              );
                                            } catch (e) {
                                              _showError('Restore failed: $e');
                                            } finally {
                                              setState(() => _busy = false);
                                            }
                                          },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadBackups() async {
    final app = GraphProvider.of(context, listen: false);
    try {
      final list = await app.storage.listBackups();
      setState(() => _backups = list);
      print('[MindMesh][Backup] Loaded ${list.length} backups');
    } catch (e) {
      _showError('Failed to list backups: $e');
    }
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

  Future<void> _exportWeb(AppState app) async {
    final payload = app.graph.toJson(lastSavedAt: DateTime.now());
    final raw = const JsonEncoder.withIndent('  ').convert(payload);
    await Clipboard.setData(ClipboardData(text: raw));
  }
}
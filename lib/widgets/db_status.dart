import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../main.dart';

/// Small cloud/status indicator for MongoDB connectivity.
/// Appears in AppBar actions and shows current persistence mode.
class DbStatusIndicator extends StatelessWidget {
  const DbStatusIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final app = GraphProvider.of(context);
    final connected = app.storage.isMongoConnected;
    final scheme = Theme.of(context).colorScheme;

    final icon = kIsWeb
        ? Icons.memory // Web uses local SharedPreferences
        : (connected ? Icons.cloud_done : Icons.cloud_off);
    final color = connected || kIsWeb ? scheme.secondary : scheme.error;
    final tooltip = kIsWeb
        ? 'Local storage (web runtime)'
        : (connected ? 'MongoDB connected' : 'MongoDB not connected');

    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, color: color),
      onPressed: () {
        final message = kIsWeb
            ? 'Running on web: using local SharedPreferences.'
            : (connected
                ? 'MongoDB is connected. Entries sync automatically.'
                : 'MongoDB is not connected. Configure MONGO_URI in .env or via --dart-define.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      },
    );
  }
}
import 'package:flutter/material.dart';
import '../models/entry.dart';

class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.entry, required this.onTap});

  final Entry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Entry: ${entry.title.isEmpty ? 'Untitled' : entry.title}',
      button: true,
      child: Card(
        child: InkWell(
          onTap: onTap,
          focusColor: Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.15),
          hoverColor: Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.10),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title.isEmpty ? 'Untitled' : entry.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  entry.snippet,
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: entry.tags.map((t) => Chip(label: Text(t))).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
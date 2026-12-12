import 'package:flutter/material.dart';

class LogsScreen extends StatelessWidget {
  final List<String> logs;
  const LogsScreen({super.key, required this.logs});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: logs.length,
      itemBuilder: (_, i) => SelectableText(
        logs[i],
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }
}

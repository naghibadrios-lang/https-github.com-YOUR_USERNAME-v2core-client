import 'package:flutter/material.dart';
import '../models/proxy_node.dart';

class RoutingScreen extends StatefulWidget {
  final List<CustomRule> rules;
  final VoidCallback onChanged;

  const RoutingScreen({super.key, required this.rules, required this.onChanged});

  @override
  State<RoutingScreen> createState() => _RoutingScreenState();
}

class _RoutingScreenState extends State<RoutingScreen> {
  final _patternCtrl = TextEditingController();
  String _type = 'domain_suffix';
  String _action = 'direct';

  void _addRule() {
    if (_patternCtrl.text.trim().isEmpty) return;
    widget.rules.add(CustomRule(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      pattern: _patternCtrl.text.trim(),
      type: _type,
      action: _action,
    ));
    _patternCtrl.clear();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _patternCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Domain / IP / App Package',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _action,
                items: const [
                  DropdownMenuItem(value: 'direct', child: Text('Direct')),
                  DropdownMenuItem(value: 'proxy', child: Text('Proxy')),
                  DropdownMenuItem(value: 'block', child: Text('Block')),
                ],
                onChanged: (v) => setState(() => _action = v!),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _addRule, child: const Text('Add')),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: widget.rules.length,
              itemBuilder: (_, i) {
                final r = widget.rules[i];
                return SwitchListTile(
                  title: Text(r.pattern),
                  subtitle: Text('${r.type} -> ${r.action.toUpperCase()}'),
                  value: r.enabled,
                  onChanged: (v) {
                    r.enabled = v;
                    widget.onChanged();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

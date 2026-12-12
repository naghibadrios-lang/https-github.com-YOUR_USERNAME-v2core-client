import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/proxy_node.dart';
import '../services/core_bridge.dart';
import '../services/singbox_config_generator.dart';
import '../services/subscription_service.dart';
import '../services/uri_parser.dart';
import '../services/warp_service.dart';
import 'logs_screen.dart';
import 'routing_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CoreBridge _bridge = CoreBridge();
  final List<ProxyNode> _nodes = [];
  final List<CustomRule> _rules = [];
  final List<String> _logs = [];

  ProxyNode? _selectedNode;
  ProxyMode _mode = ProxyMode.systemProxy;
  RoutingProfile _routing = RoutingProfile.smartBypass;
  bool _isConnected = false;
  bool _isBusy = false;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _bridge.logs.listen((line) {
      if (mounted) {
        setState(() {
          _logs.add(line);
          if (_logs.length > 500) _logs.removeAt(0);
        });
      }
    });
  }

  Future<void> _toggleConnection() async {
    if (_isConnected) {
      await _bridge.stop();
      setState(() => _isConnected = false);
      return;
    }
    if (_selectedNode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select, import, or generate a server node first.')),
      );
      return;
    }
    try {
      final jsonConfig = SingboxConfigGenerator.generate(
        activeNode: _selectedNode!,
        mode: _mode,
        routingProfile: _routing,
        customRules: _rules,
      );
      await _bridge.start(configJson: jsonConfig, mode: _mode);
      setState(() => _isConnected = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connection failed: $e')),
        );
      }
    }
  }

  Future<void> _importFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text == null) return;
    final text = data!.text!.trim();
    if (text.startsWith('http://') || text.startsWith('https://')) {
      await _fetchSubscriptionUrl(text);
      return;
    }
    final parsed = UriParser.parseSubscriptionBody(text);
    if (parsed.isNotEmpty) {
      setState(() {
        _nodes.addAll(parsed);
        _selectedNode ??= parsed.first;
      });
    }
  }

  Future<void> _showSubscriptionDialog() async {
    final ctrl = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Subscription URL'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'https://example.com/sub/...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Import')),
        ],
      ),
    );
    if (url != null && url.isNotEmpty) {
      await _fetchSubscriptionUrl(url);
    }
  }

  Future<void> _fetchSubscriptionUrl(String url) async {
    setState(() => _isBusy = true);
    try {
      final nodes = await SubscriptionService.fetchNodes(url);
      if (mounted) {
        setState(() {
          _nodes.addAll(nodes);
          _selectedNode ??= nodes.isNotEmpty ? nodes.first : null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported ${nodes.length} nodes from subscription.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Subscription error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _generateWarpNode() async {
    setState(() => _isBusy = true);
    try {
      final warpNode = await WarpService.registerFreeWarp();
      if (mounted) {
        setState(() {
          _nodes.insert(0, warpNode);
          _selectedNode = warpNode;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cloudflare WARP config generated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('WARP generation failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pingAll() async {
    for (final node in _nodes) {
      final ms = await SubscriptionService.testTcpPing(node.server, node.port);
      if (mounted) setState(() => node.latencyMs = ms);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      RoutingScreen(
        rules: _rules,
        onChanged: () => setState(() {}),
      ),
      LogsScreen(logs: _logs),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('V2Core Client'),
        actions: [
          if (_isBusy)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
          IconButton(
            tooltip: 'Generate Free WARP',
            icon: const Icon(Icons.bolt),
            onPressed: _isBusy ? null : _generateWarpNode,
          ),
          IconButton(
            tooltip: 'Add Subscription URL (https://)',
            icon: const Icon(Icons.link),
            onPressed: _isBusy ? null : _showSubscriptionDialog,
          ),
          IconButton(
            tooltip: 'Import from Clipboard',
            icon: const Icon(Icons.content_paste_go),
            onPressed: _isBusy ? null : _importFromClipboard,
          ),
          IconButton(
            tooltip: 'Ping All Nodes',
            icon: const Icon(Icons.speed),
            onPressed: _pingAll,
          ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.shield_outlined), label: 'Connect'),
          NavigationDestination(icon: Icon(Icons.alt_route), label: 'Routing'),
          NavigationDestination(icon: Icon(Icons.terminal), label: 'Logs'),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return Column(
      children: [
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isConnected ? 'Connected' : 'Disconnected',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(_selectedNode?.name ?? 'No server selected'),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: _toggleConnection,
                      icon: Icon(_isConnected ? Icons.stop : Icons.play_arrow),
                      label: Text(_isConnected ? 'Disconnect' : 'Connect'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('System Proxy'),
                      selected: _mode == ProxyMode.systemProxy,
                      onSelected: (_) => setState(() => _mode = ProxyMode.systemProxy),
                    ),
                    ChoiceChip(
                      label: const Text('TUN (VPN)'),
                      selected: _mode == ProxyMode.tun,
                      onSelected: (_) => setState(() => _mode = ProxyMode.tun),
                    ),
                    ChoiceChip(
                      label: const Text('Smart Bypass'),
                      selected: _routing == RoutingProfile.smartBypass,
                      onSelected: (_) => setState(() => _routing = RoutingProfile.smartBypass),
                    ),
                    ChoiceChip(
                      label: const Text('Global'),
                      selected: _routing == RoutingProfile.global,
                      onSelected: (_) => setState(() => _routing = RoutingProfile.global),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _nodes.length,
            itemBuilder: (context, index) {
              final node = _nodes[index];
              final selected = node.id == _selectedNode?.id;
              return ListTile(
                selected: selected,
                leading: CircleAvatar(child: Text(node.protocolLabel.substring(0, 2))),
                title: Text(node.name),
                subtitle: Text('${node.protocolLabel} • ${node.server}:${node.port}'),
                trailing: Text(
                  node.latencyMs != null ? '${node.latencyMs} ms' : '-',
                  style: TextStyle(
                    color: (node.latencyMs ?? 9999) < 300 ? Colors.greenAccent : Colors.orangeAccent,
                  ),
                ),
                onTap: () => setState(() => _selectedNode = node),
              );
            },
          ),
        ),
      ],
    );
  }
}

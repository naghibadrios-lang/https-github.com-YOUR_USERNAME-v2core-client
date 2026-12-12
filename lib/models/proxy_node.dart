enum ProxyProtocol {
  vless,
  vmess,
  trojan,
  shadowsocks,
  hysteria2,
  tuic,
  wireguard,
}

enum ProxyMode {
  systemProxy,
  tun,
}

enum RoutingProfile {
  smartBypass, // Bypass LAN & local/IR domains
  global,      // Proxy everything
  direct,      // Direct all
}

class ProxyNode {
  final String id;
  final String name;
  final ProxyProtocol protocol;
  final String server;
  final int port;
  final Map<String, dynamic> settings;
  final String? subscriptionId;
  int? latencyMs;

  ProxyNode({
    required this.id,
    required this.name,
    required this.protocol,
    required this.server,
    required this.port,
    required this.settings,
    this.subscriptionId,
    this.latencyMs,
  });

  String get protocolLabel => protocol.name.toUpperCase();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'protocol': protocol.name,
        'server': server,
        'port': port,
        'settings': settings,
        'subscriptionId': subscriptionId,
        'latencyMs': latencyMs,
      };

  factory ProxyNode.fromJson(Map<String, dynamic> json) => ProxyNode(
        id: json['id'] as String,
        name: json['name'] as String,
        protocol: ProxyProtocol.values.byName(json['protocol'] as String),
        server: json['server'] as String,
        port: json['port'] as int,
        settings: Map<String, dynamic>.from(json['settings'] as Map),
        subscriptionId: json['subscriptionId'] as String?,
        latencyMs: json['latencyMs'] as int?,
      );
}

class SubscriptionItem {
  final String id;
  final String name;
  final String url;
  final DateTime? lastUpdated;
  final int? usedBytes;
  final int? totalBytes;
  final DateTime? expireAt;

  SubscriptionItem({
    required this.id,
    required this.name,
    required this.url,
    this.lastUpdated,
    this.usedBytes,
    this.totalBytes,
    this.expireAt,
  });
}

class CustomRule {
  final String id;
  final String pattern; // domain, domain_suffix, ip_cidr, or package_name
  final String type;    // 'domain_suffix', 'ip_cidr', 'package_name'
  final String action;  // 'direct', 'proxy', 'block'
  bool enabled;

  CustomRule({
    required this.id,
    required this.pattern,
    required this.type,
    required this.action,
    this.enabled = true,
  });
}

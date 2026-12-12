import 'dart:convert';
import '../models/proxy_node.dart';

/// Generates modern sing-box (1.12+) JSON configuration without deprecated DNS formats.
class SingboxConfigGenerator {
  static String generate({
    required ProxyNode activeNode,
    required ProxyMode mode,
    required RoutingProfile routingProfile,
    List<ProxyNode> failoverNodes = const [],
    List<CustomRule> customRules = const [],
    bool enableFakeIp = false,
    int socksPort = 10808,
    int httpPort = 10809,
    String remoteDns = 'https://1.1.1.1/dns-query',
    String directDns = 'https://223.5.5.5/dns-query',
  }) {
    final outbounds = <Map<String, dynamic>>[];

    final primaryOutbound = _buildOutbound(activeNode, tag: 'proxy-main');
    outbounds.add(primaryOutbound);

    if (failoverNodes.isNotEmpty) {
      final tags = <String>['proxy-main'];
      for (var i = 0; i < failoverNodes.length; i++) {
        final tag = 'proxy-alt-$i';
        tags.add(tag);
        outbounds.add(_buildOutbound(failoverNodes[i], tag: tag));
      }
      outbounds.insert(0, {
        'type': 'urltest',
        'tag': 'proxy',
        'outbounds': tags,
        'url': 'https://www.gstatic.com/generate_204',
        'interval': '3m',
        'tolerance': 50,
      });
    } else {
      primaryOutbound['tag'] = 'proxy';
    }

    outbounds.add({'type': 'direct', 'tag': 'direct'});

    final inbounds = <Map<String, dynamic>>[
      {
        'type': 'mixed',
        'tag': 'mixed-in',
        'listen': '127.0.0.1',
        'listen_port': socksPort,
      },
    ];

    if (mode == ProxyMode.tun) {
      inbounds.add({
        'type': 'tun',
        'tag': 'tun-in',
        'interface_name': 'v2core_tun',
        'address': ['172.19.0.1/30'],
        'mtu': 9000,
        'auto_route': true,
        'strict_route': true,
        'stack': 'system',
      });
    }

    final routeRules = <Map<String, dynamic>>[
      {'action': 'sniff'},
      {'protocol': 'dns', 'action': 'hijack-dns'},
      {'ip_is_private': true, 'outbound': 'direct'},
    ];

    for (final rule in customRules.where((r) => r.enabled)) {
      if (rule.action == 'block') {
        routeRules.add({rule.type: [rule.pattern], 'action': 'reject'});
      } else {
        routeRules.add({rule.type: [rule.pattern], 'outbound': rule.action});
      }
    }

    if (routingProfile == RoutingProfile.smartBypass) {
      routeRules.add({
        'domain_suffix': ['.ir'],
        'outbound': 'direct',
      });
    } else if (routingProfile == RoutingProfile.direct) {
      routeRules.add({'outbound': 'direct'});
    }

    final config = {
      'log': {
        'level': 'info',
        'timestamp': true,
      },
      'dns': {
        'servers': [
          {
            'tag': 'dns-remote',
            'type': 'https',
            'server': Uri.parse(remoteDns).host,
            'detour': 'proxy',
          },
          {
            'tag': 'dns-direct',
            'type': 'udp',
            'server': '8.8.8.8',
          },
        ],
        'rules': [
          if (routingProfile == RoutingProfile.smartBypass)
            {'domain_suffix': ['.ir'], 'server': 'dns-direct'},
        ],
        'final': 'dns-remote',
        'strategy': 'prefer_ipv4',
      },
      'inbounds': inbounds,
      'outbounds': outbounds,
      'route': {
        'rules': routeRules,
        'final': routingProfile == RoutingProfile.direct ? 'direct' : 'proxy',
        'auto_detect_interface': true,
      },
    };

    return const JsonEncoder.withIndent('  ').convert(config);
  }

  static Map<String, dynamic> _buildOutbound(ProxyNode node, {required String tag}) {
    final s = node.settings;
    switch (node.protocol) {
      case ProxyProtocol.vless:
        final out = <String, dynamic>{
          'type': 'vless',
          'tag': tag,
          'server': node.server,
          'server_port': node.port,
          'uuid': s['uuid'],
          if ((s['flow'] ?? '').toString().isNotEmpty) 'flow': s['flow'],
        };
        _attachTlsAndTransport(out, s);
        return out;
      case ProxyProtocol.vmess:
        final out = <String, dynamic>{
          'type': 'vmess',
          'tag': tag,
          'server': node.server,
          'server_port': node.port,
          'uuid': s['uuid'],
          'security': s['security'] ?? 'auto',
          'alter_id': s['alterId'] ?? 0,
        };
        _attachTlsAndTransport(out, s);
        return out;
      case ProxyProtocol.trojan:
        final out = <String, dynamic>{
          'type': 'trojan',
          'tag': tag,
          'server': node.server,
          'server_port': node.port,
          'password': s['password'],
        };
        _attachTlsAndTransport(out, s);
        return out;
      case ProxyProtocol.shadowsocks:
        return {
          'type': 'shadowsocks',
          'tag': tag,
          'server': node.server,
          'server_port': node.port,
          'method': s['method'],
          'password': s['password'],
        };
      case ProxyProtocol.hysteria2:
        return {
          'type': 'hysteria2',
          'tag': tag,
          'server': node.server,
          'server_port': node.port,
          'password': s['password'],
          'tls': {
            'enabled': true,
            'server_name': s['sni'] ?? node.server,
            'insecure': s['insecure'] == true,
          },
        };
      case ProxyProtocol.tuic:
        return {
          'type': 'tuic',
          'tag': tag,
          'server': node.server,
          'server_port': node.port,
          'uuid': s['uuid'] ?? '',
          'password': s['password'] ?? '',
          'tls': {'enabled': true, 'server_name': s['sni'] ?? node.server},
        };
      case ProxyProtocol.wireguard:
        return {
          'type': 'wireguard',
          'tag': tag,
          'server': node.server,
          'server_port': node.port,
          'local_address': s['local_address'],
          'private_key': s['private_key'],
          'peer_public_key': s['peer_public_key'],
          if (s['reserved'] != null) 'reserved': s['reserved'],
          'mtu': s['mtu'] ?? 1280,
        };
    }
  }

  static void _attachTlsAndTransport(Map<String, dynamic> out, Map<String, dynamic> s) {
    final sec = (s['security'] ?? '').toString();
    if (sec == 'tls' || sec == 'reality' || s['tls'] == true) {
      final tls = <String, dynamic>{
        'enabled': true,
        if ((s['sni'] ?? '').toString().isNotEmpty) 'server_name': s['sni'],
        if ((s['fp'] ?? '').toString().isNotEmpty)
          'utls': {'enabled': true, 'fingerprint': s['fp']},
      };
      if (sec == 'reality') {
        tls['reality'] = {
          'enabled': true,
          'public_key': s['pbk'] ?? '',
          'short_id': s['sid'] ?? '',
        };
      }
      out['tls'] = tls;
    }

    final netType = (s['type'] ?? 'tcp').toString();
    if (netType == 'ws') {
      out['transport'] = {
        'type': 'ws',
        'path': s['path'] ?? '/',
        if ((s['host'] ?? '').toString().isNotEmpty)
          'headers': {'Host': s['host']},
      };
    } else if (netType == 'grpc') {
      out['transport'] = {
        'type': 'grpc',
        'service_name': s['serviceName'] ?? '',
      };
    }
  }
}

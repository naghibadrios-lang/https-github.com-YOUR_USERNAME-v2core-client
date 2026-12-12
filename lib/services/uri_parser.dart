import 'dart:convert';
import '../models/proxy_node.dart';

class UriParser {
  static List<ProxyNode> parseSubscriptionBody(String body, {String? subId}) {
    final trimmed = body.trim();
    String decoded = trimmed;
    if (!trimmed.contains('://')) {
      try {
        final normalized = base64.normalize(trimmed.replaceAll(RegExp(r'\s+'), ''));
        decoded = utf8.decode(base64Decode(normalized));
      } catch (_) {
        decoded = trimmed;
      }
    }

    final lines = decoded.split(RegExp(r'\r?\n'));
    final nodes = <ProxyNode>[];
    for (final line in lines) {
      final uri = line.trim();
      if (uri.isEmpty) continue;
      final node = parseSingleUri(uri, subId: subId);
      if (node != null) nodes.add(node);
    }
    return nodes;
  }

  static ProxyNode? parseSingleUri(String rawUri, {String? subId}) {
    try {
      if (rawUri.startsWith('vless://')) return _parseVless(rawUri, subId);
      if (rawUri.startsWith('vmess://')) return _parseVmess(rawUri, subId);
      if (rawUri.startsWith('trojan://')) return _parseTrojan(rawUri, subId);
      if (rawUri.startsWith('ss://')) return _parseShadowsocks(rawUri, subId);
      if (rawUri.startsWith('hy2://') || rawUri.startsWith('hysteria2://')) {
        return _parseHysteria2(rawUri, subId);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static ProxyNode _parseVless(String raw, String? subId) {
    final uri = Uri.parse(raw);
    final q = uri.queryParameters;
    return ProxyNode(
      id: DateTime.now().microsecondsSinceEpoch.toString() + uri.host,
      name: uri.fragment.isNotEmpty ? Uri.decodeComponent(uri.fragment) : '${uri.host}:${uri.port}',
      protocol: ProxyProtocol.vless,
      server: uri.host,
      port: uri.port == 0 ? 443 : uri.port,
      subscriptionId: subId,
      settings: {
        'uuid': uri.userInfo,
        'flow': q['flow'] ?? '',
        'security': q['security'] ?? 'none',
        'sni': q['sni'] ?? '',
        'fp': q['fp'] ?? 'chrome',
        'pbk': q['pbk'] ?? '',
        'sid': q['sid'] ?? '',
        'type': q['type'] ?? 'tcp',
        'path': q['path'] ?? '/',
        'host': q['host'] ?? '',
        'serviceName': q['serviceName'] ?? '',
        'alpn': q['alpn'] ?? '',
      },
    );
  }

  static ProxyNode _parseVmess(String raw, String? subId) {
    final b64 = raw.substring('vmess://'.length);
    final jsonStr = utf8.decode(base64Decode(base64.normalize(b64)));
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    return ProxyNode(
      id: DateTime.now().microsecondsSinceEpoch.toString() + (map['add'] ?? ''),
      name: (map['ps'] ?? '${map['add']}:${map['port']}').toString(),
      protocol: ProxyProtocol.vmess,
      server: map['add'].toString(),
      port: int.tryParse(map['port'].toString()) ?? 443,
      subscriptionId: subId,
      settings: {
        'uuid': map['id'] ?? '',
        'alterId': int.tryParse(map['aid']?.toString() ?? '0') ?? 0,
        'security': map['scy'] ?? 'auto',
        'tls': map['tls'] == 'tls',
        'sni': map['sni'] ?? map['host'] ?? '',
        'type': map['net'] ?? 'tcp',
        'path': map['path'] ?? '/',
        'host': map['host'] ?? '',
      },
    );
  }

  static ProxyNode _parseTrojan(String raw, String? subId) {
    final uri = Uri.parse(raw);
    final q = uri.queryParameters;
    return ProxyNode(
      id: DateTime.now().microsecondsSinceEpoch.toString() + uri.host,
      name: uri.fragment.isNotEmpty ? Uri.decodeComponent(uri.fragment) : '${uri.host}:${uri.port}',
      protocol: ProxyProtocol.trojan,
      server: uri.host,
      port: uri.port == 0 ? 443 : uri.port,
      subscriptionId: subId,
      settings: {
        'password': uri.userInfo,
        'sni': q['sni'] ?? uri.host,
        'fp': q['fp'] ?? 'chrome',
        'type': q['type'] ?? 'tcp',
        'path': q['path'] ?? '/',
        'host': q['host'] ?? '',
      },
    );
  }

  static ProxyNode _parseShadowsocks(String raw, String? subId) {
    final uri = Uri.parse(raw);
    String method = 'aes-256-gcm';
    String password = '';
    if (uri.userInfo.contains(':')) {
      final parts = uri.userInfo.split(':');
      method = parts[0];
      password = parts.sublist(1).join(':');
    } else if (uri.userInfo.isNotEmpty) {
      final decoded = utf8.decode(base64Decode(base64.normalize(uri.userInfo)));
      final parts = decoded.split(':');
      method = parts[0];
      password = parts.sublist(1).join(':');
    }
    return ProxyNode(
      id: DateTime.now().microsecondsSinceEpoch.toString() + uri.host,
      name: uri.fragment.isNotEmpty ? Uri.decodeComponent(uri.fragment) : '${uri.host}:${uri.port}',
      protocol: ProxyProtocol.shadowsocks,
      server: uri.host,
      port: uri.port,
      subscriptionId: subId,
      settings: {'method': method, 'password': password},
    );
  }

  static ProxyNode _parseHysteria2(String raw, String? subId) {
    final normalized = raw.replaceFirst('hy2://', 'hysteria2://');
    final uri = Uri.parse(normalized);
    final q = uri.queryParameters;
    return ProxyNode(
      id: DateTime.now().microsecondsSinceEpoch.toString() + uri.host,
      name: uri.fragment.isNotEmpty ? Uri.decodeComponent(uri.fragment) : '${uri.host}:${uri.port}',
      protocol: ProxyProtocol.hysteria2,
      server: uri.host,
      port: uri.port == 0 ? 443 : uri.port,
      subscriptionId: subId,
      settings: {
        'password': uri.userInfo,
        'sni': q['sni'] ?? uri.host,
        'insecure': q['insecure'] == '1',
        'obfs': q['obfs'] ?? '',
        'obfs-password': q['obfs-password'] ?? '',
      },
    );
  }
}

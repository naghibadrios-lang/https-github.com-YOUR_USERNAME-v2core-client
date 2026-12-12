import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:http/http.dart' as http;
import '../models/proxy_node.dart';

class WarpService {
  static Future<ProxyNode> registerFreeWarp({
    String endpointHost = '162.159.192.1',
    int endpointPort = 2408,
  }) async {
    final algorithm = X25519();
    final keyPair = await algorithm.newKeyPair();
    final privateKeyBytes = await keyPair.extractPrivateKeyBytes();
    final publicKey = await keyPair.extractPublicKey();

    final privB64 = base64Encode(privateKeyBytes);
    final pubB64 = base64Encode(publicKey.bytes);

    final body = jsonEncode({
      'key': pubB64,
      'install_id': '',
      'fcm_token': '',
      'tos': DateTime.now().toUtc().toIso8601String(),
      'model': 'PC',
      'type': 'Android',
      'locale': 'en_US',
    });

    final resp = await http
        .post(
          Uri.parse('https://api.cloudflareclient.com/v0a2158/reg'),
          headers: {
            'Content-Type': 'application/json; charset=UTF-8',
            'User-Agent': 'okhttp/3.12.1',
            'CF-Client-Version': 'a-6.11-2223',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 15));

    if (resp.statusCode != 200) {
      throw Exception('WARP registration failed (HTTP ${resp.statusCode})');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final cfg = data['config'] as Map<String, dynamic>;
    final peers = cfg['peers'] as List<dynamic>;
    final peerPubKey = (peers.first as Map<String, dynamic>)['public_key'] as String;
    final addresses = (cfg['interface'] as Map<String, dynamic>)['addresses'] as Map<String, dynamic>;
    final v4 = addresses['v4'] as String? ?? '172.16.0.2';
    final v6 = addresses['v6'] as String?;

    final clientIdB64 = cfg['client_id'] as String? ?? '';
    List<int> reserved = [0, 0, 0];
    if (clientIdB64.isNotEmpty) {
      final raw = base64Decode(clientIdB64);
      if (raw.length >= 3) {
        reserved = [raw[0], raw[1], raw[2]];
      }
    }

    return ProxyNode(
      id: 'warp_${DateTime.now().millisecondsSinceEpoch}',
      name: 'Cloudflare WARP (Free)',
      protocol: ProxyProtocol.wireguard,
      server: endpointHost,
      port: endpointPort,
      settings: {
        'private_key': privB64,
        'peer_public_key': peerPubKey,
        'local_address': [
          '$v4/32',
          if (v6 != null && v6.isNotEmpty) '$v6/128',
        ],
        'reserved': reserved,
        'mtu': 1280,
      },
    );
  }
}

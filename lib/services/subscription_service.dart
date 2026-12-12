import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/proxy_node.dart';
import 'uri_parser.dart';

class SubscriptionService {
  static Future<List<ProxyNode>> fetchNodes(String url, {String? subId}) async {
    final resp = await http.get(
      Uri.parse(url),
      headers: {'User-Agent': 'V2CoreClient/1.0 (sing-box)'},
    ).timeout(const Duration(seconds: 15));

    if (resp.statusCode != 200) {
      throw Exception('HTTP ${resp.statusCode} while updating subscription');
    }
    return UriParser.parseSubscriptionBody(resp.body, subId: subId);
  }

  static Future<int?> testTcpPing(String host, int port) async {
    final sw = Stopwatch()..start();
    try {
      final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 3));
      sw.stop();
      await socket.close();
      return sw.elapsedMilliseconds;
    } catch (_) {
      return null;
    }
  }
}

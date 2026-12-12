import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../models/proxy_node.dart';

class CoreBridge {
  static const _channel = MethodChannel('com.v2core.client/vpn');
  Process? _windowsProcess;
  final _logController = StreamController<String>.broadcast();
  Stream<String> get logs => _logController.stream;

  bool isConnected = false;

  Future<void> start({
    required String configJson,
    required ProxyMode mode,
    int socksPort = 10808,
    List<String> disallowedApps = const [],
  }) async {
    final dir = await getApplicationSupportDirectory();
    final configFile = File('${dir.path}${Platform.pathSeparator}config.json');
    await configFile.writeAsString(configJson);

    if (Platform.isAndroid) {
      await _channel.invokeMethod('startVpn', {
        'configPath': configFile.path,
        'disallowedApps': disallowedApps,
      });
      isConnected = true;
      _logController.add('[INFO] Android VpnService started.');
      return;
    }

    if (Platform.isWindows) {
      await stop();
      final exeDir = File(Platform.resolvedExecutable).parent.path;
      final singBoxExe = '$exeDir\\sing-box.exe';
      if (!File(singBoxExe).existsSync()) {
        throw Exception('sing-box.exe not found at $singBoxExe');
      }

      _windowsProcess = await Process.start(
        singBoxExe,
        ['run', '-c', configFile.path],
        workingDirectory: exeDir,
      );

      _windowsProcess!.stdout.transform(utf8.decoder).listen((data) {
        _logController.add(data.trim());
      });
      _windowsProcess!.stderr.transform(utf8.decoder).listen((data) {
        _logController.add('[CORE] ${data.trim()}');
      });

      if (mode == ProxyMode.systemProxy) {
        await _setWindowsSystemProxy(true, '127.0.0.1:$socksPort');
      }
      isConnected = true;
    }
  }

  Future<void> stop() async {
    if (Platform.isAndroid) {
      await _channel.invokeMethod('stopVpn');
    } else if (Platform.isWindows) {
      await _setWindowsSystemProxy(false, '');
      _windowsProcess?.kill();
      _windowsProcess = null;
    }
    isConnected = false;
    _logController.add('[INFO] Core stopped.');
  }

  Future<void> _setWindowsSystemProxy(bool enable, String server) async {
    const regPath = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings';
    if (enable) {
      await Process.run('reg', ['add', regPath, '/v', 'ProxyEnable', '/t', 'REG_DWORD', '/d', '1', '/f']);
      await Process.run('reg', ['add', regPath, '/v', 'ProxyServer', '/t', 'REG_SZ', '/d', server, '/f']);
      await Process.run('reg', ['add', regPath, '/v', 'ProxyOverride', '/t', 'REG_SZ', '/d', 'localhost;127.*;10.*;192.168.*;<local>', '/f']);
    } else {
      await Process.run('reg', ['add', regPath, '/v', 'ProxyEnable', '/t', 'REG_DWORD', '/d', '0', '/f']);
    }
  }
}

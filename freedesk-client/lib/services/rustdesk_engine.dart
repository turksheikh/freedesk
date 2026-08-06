import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import '../config.dart';

enum EngineState { notInstalled, downloading, ready, running, error }

class RustDeskEngine extends ChangeNotifier {
  EngineState _state = EngineState.notInstalled;
  double _downloadProgress = 0;
  Process? _serverProcess;
  String? _enginePath;
  String? _configDir;
  String? _configPath;
  String? _peerId;

  EngineState get state => _state;
  double get downloadProgress => _downloadProgress;
  bool get isReady => _state == EngineState.ready || _state == EngineState.running;
  String? get peerId => _peerId;

  static const String _downloadUrl =
      'https://github.com/rustdesk/rustdesk/releases/download/1.3.8/rustdesk-1.3.8-x86_64.exe';

  Future<void> initialize() async {
    final dir = await _getEngineDir();
    _configDir = dir;
    _enginePath = '$dir\\rustdesk.exe';

    if (File(_enginePath!).existsSync()) {
      _writeConfig();
      _tryLoadPeerId();
      _state = EngineState.ready;
      notifyListeners();
      return;
    }

    await _download();
    _state = EngineState.ready;
    notifyListeners();
  }

  void _tryLoadPeerId() {
    try {
      final pubFile = File('$_configDir\\id_ed25519.pub');
      if (pubFile.existsSync()) {
        _peerId = _computePeerId(pubFile.readAsBytesSync());
      }
    } catch (_) {
      _peerId = null;
    }
  }

  String _computePeerId(Uint8List publicKeyBytes) {
    final hash = sha256.convert(publicKeyBytes).bytes;
    final truncated = Uint8List.fromList(hash.sublist(0, 6));
    final padded = Uint8List(8);
    padded.setRange(0, 6, truncated);
    final id = ByteData.view(padded.buffer).getUint64(0, Endian.little);
    return id.toString().substring(0, 10);
  }

  Future<String> _getEngineDir() async {
    final appDir = await getApplicationSupportDirectory();
    final dir = Directory('${appDir.path}\\FreeDesk\\engine');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir.path;
  }

  void _writeConfig() {
    final config = 'rendezvous_server = ${AppConfig.idServer}:${AppConfig.idServerPort}\n'
        'key = ${AppConfig.serverKey}\n';
    File('$_configDir\\RustDesk2.toml').writeAsStringSync(config);
  }

  Future<void> _download() async {
    _state = EngineState.downloading;
    _downloadProgress = 0;
    notifyListeners();

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(_downloadUrl));
      final response = await client.send(request);
      final total = response.contentLength ?? 0;
      final file = File(_enginePath!);
      final sink = file.openWrite();
      int received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          _downloadProgress = received / total;
          notifyListeners();
        }
      }
      await sink.close();
      _writeConfig();
    } catch (e) {
      _state = EngineState.error;
      notifyListeners();
      rethrow;
    } finally {
      client.close();
    }
  }

  Future<String?> startServer() async {
    if (!isReady) await initialize();
    if (_serverProcess != null) return _peerId;

    _serverProcess = await Process.start(
      _enginePath!,
      ['--server'],
      workingDirectory: _configDir,
      mode: ProcessStartMode.detached,
    );

    await Future.delayed(const Duration(seconds: 3));
    _tryLoadPeerId();

    _state = EngineState.running;
    notifyListeners();
    return _peerId;
  }

  Future<Process> launchConnection(String peerId, {String? password}) async {
    if (!isReady) await initialize();
    final args = ['--connect', peerId];
    if (password != null) args.addAll(['--password', password]);
    return Process.start(_enginePath!, args, workingDirectory: _configDir);
  }

  void stopServer() {
    _serverProcess?.kill();
    _serverProcess = null;
    _state = EngineState.ready;
    notifyListeners();
  }

  @override
  void dispose() {
    stopServer();
    super.dispose();
  }
}
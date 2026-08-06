import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../config.dart';

enum SocketEvent {
  connectionRequest,
  requestAccepted,
  requestRejected,
  requestCancelled,
}

class SocketService extends ChangeNotifier {
  io.Socket? _socket;
  String? _token;
  final _events = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get events => _events.stream;

  void connect(String token) {
    _token = token;
    _socket?.dispose();
    _socket = io.io(
      AppConfig.wsUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .setQuery({'token': token})
          .build(),
    );

    _socket!.on('connection_request', (data) {
      _events.add({...data, 'type': 'connection_request'});
      notifyListeners();
    });
    _socket!.on('request_accepted', (data) {
      _events.add({...data, 'type': 'request_accepted'});
      notifyListeners();
    });
    _socket!.on('request_rejected', (data) {
      _events.add({...data, 'type': 'request_rejected'});
      notifyListeners();
    });
    _socket!.on('request_cancelled', (data) {
      _events.add({...data, 'type': 'request_cancelled'});
      notifyListeners();
    });

    _socket!.onConnect((_) => debugPrint('WebSocket connected'));
    _socket!.onDisconnect((_) => debugPrint('WebSocket disconnected'));
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }

  @override
  void dispose() {
    disconnect();
    _events.close();
    super.dispose();
  }
}
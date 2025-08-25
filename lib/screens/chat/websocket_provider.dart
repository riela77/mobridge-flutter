// lib/screens/chat/websocket_provider.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class WebSocketProvider extends ChangeNotifier {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _keepAlive;
  bool _connected = false;
  bool _autoReconnect = true;
  int _reconnectAttempt = 0;

  String? lastReceivedMessage;

  bool checkConnection() => _connected;

  void connect(String wsUrl) {
    // 정리
    _keepAlive?.cancel();
    _sub?.cancel();
    _channel?.sink.close();

    _connected = false;
    notifyListeners();

    try {
      final ch = WebSocketChannel.connect(Uri.parse(wsUrl));
      _channel = ch;

      _sub = ch.stream.listen(
            (event) => _onIncoming(event),
        onError: (e) {
          _log('WS error: $e');
          _setDisconnected();
          _scheduleReconnect(wsUrl);
        },
        onDone: () {
          _log('WS closed');
          _setDisconnected();
          _scheduleReconnect(wsUrl);
        },
        cancelOnError: false,
      );

      // 1초 후에도 이벤트가 없으면 일단 Connected로 표기
      Future.delayed(const Duration(seconds: 1), () {
        if (_channel != null && !_connected) {
          _connected = true;
          notifyListeners();
        }
      });

      // keep-alive ping
      _keepAlive = Timer.periodic(const Duration(seconds: 25), (_) {
        _channel?.sink.add(jsonEncode({"type": "ping", "from": "flutter"}));
      });

      _reconnectAttempt = 0;
      _log('WS connecting...');
    } catch (e) {
      _log('Connect exception: $e');
      _setDisconnected();
      _scheduleReconnect(wsUrl);
    }
  }

  void _onIncoming(dynamic event) {
    _connected = true;

    String raw = '';
    if (event is String) {
      raw = event;
    } else if (event is Uint8List) {
      try {
        raw = utf8.decode(event);
      } catch (_) {
        raw = '[binary ${event.length} bytes]';
      }
    } else {
      raw = event.toString();
    }

    lastReceivedMessage = raw;
    notifyListeners();
  }

  void _setDisconnected() {
    _connected = false;
    notifyListeners();
  }

  void _scheduleReconnect(String wsUrl) {
    if (!_autoReconnect) return;
    _reconnectAttempt++;
    final delay = Duration(seconds: (2 * _reconnectAttempt).clamp(2, 10));
    _log('Reconnecting in ${delay.inSeconds}s...');
    Future.delayed(delay, () {
      if (_autoReconnect) connect(wsUrl);
    });
  }

  void sendStartMessage(String jsonString) {
    _channel?.sink.add(jsonString);
  }

  void sendText(Map<String, dynamic> payload) {
    _channel?.sink.add(jsonEncode(payload));
  }

  void sendMessageAsBinary(Uint8List bytes) {
    _channel?.sink.add(bytes);
  }

  void listen() {
    // 기존 코드 호환용 (실제 리스닝은 connect에서 함)
  }

  void _log(String m) {
    if (kDebugMode) print(m);
  }

  @override
  void dispose() {
    _autoReconnect = false;
    _keepAlive?.cancel();
    _sub?.cancel();
    _channel?.sink.close();
    super.dispose();
  }
}

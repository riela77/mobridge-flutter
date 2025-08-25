import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';

/// JSON(text) -> m4a(바이너리) -> wav(바이너리) 순으로 들어오는 스트림을
/// 수신/저장/재생까지 담당하는 단일 클래스.
class WsTextWavClient {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;

  bool _connecting = false;
  bool _connected = false;

  // 최근 수신 결과(즉시 접근용)
  String? lastText;
  String? lastInputAudioPath; // m4a
  String? lastWavPath;        // wav

  final _player = AudioPlayer();

  // 이벤트 스트림(필요한 곳에서 listen)
  final StreamController<String> _logCtrl = StreamController.broadcast();
  final StreamController<String?> _textCtrl = StreamController.broadcast();
  final StreamController<String?> _m4aPathCtrl = StreamController.broadcast();
  final StreamController<String?> _wavPathCtrl = StreamController.broadcast();
  final StreamController<bool> _stateCtrl = StreamController.broadcast(); // 연결상태

  Stream<String> get logs => _logCtrl.stream;
  Stream<String?> get textStream => _textCtrl.stream;
  Stream<String?> get m4aPathStream => _m4aPathCtrl.stream;
  Stream<String?> get wavPathStream => _wavPathCtrl.stream;
  Stream<bool> get connectionState => _stateCtrl.stream;

  bool get isConnecting => _connecting;
  bool get isConnected => _connected;

  void _log(String msg) {
    final ts = DateTime.now().toIso8601String().substring(11, 19);
    _logCtrl.add('[$ts] $msg');
  }

  Future<String> _saveBytes(Uint8List bytes, String filename) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  bool _looksLikeWav(Uint8List b) {
    if (b.lengthInBytes < 12) return false;
    return String.fromCharCodes(b.sublist(0, 4)) == 'RIFF';
  }

  bool _looksLikeMp4M4a(Uint8List b) {
    if (b.lengthInBytes < 12) return false;
    final s1 = ascii.decode(b.sublist(4, 8), allowInvalid: true);
    final s2 = ascii.decode(b.sublist(8, 12), allowInvalid: true);
    return s1 == 'ftyp' || s2 == 'ftyp';
  }

  Future<void> connect(String url) async {
    if (_connected || _connecting) return;
    if (url.trim().isEmpty) {
      _log('❌ URL이 비어있습니다.');
      return;
    }

    _connecting = true;
    _stateCtrl.add(_connected);
    _log('🔌 연결 시도: $url');

    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));

      // web_socket_channel 3.x 에서 지원 (플랫폼/환경에 따라 없어도 됨)
      try { await _channel!.ready; } catch (_) {}

      _sub = _channel!.stream.listen((event) async {
        if (event is String) {
          _log('📨 텍스트 수신: $event');
          try {
            final obj = jsonDecode(event);
            if (obj is Map) {
              lastText = obj['userText']?.toString();
              _log('➡️ JSON OK | type=${obj['type']}, userText="${lastText ?? ''}"');
            } else {
              lastText = event;
            }
          } catch (_) {
            lastText = event;
          }
          _textCtrl.add(lastText);
        } else if (event is List<int>) {
          await _handleBinary(Uint8List.fromList(event));
        } else if (event is ByteBuffer) {
          await _handleBinary(Uint8List.view(event));
        } else {
          _log('❓ 알 수 없는 이벤트 타입: ${event.runtimeType}');
        }
      }, onDone: () {
        _log('🔌 서버가 연결을 종료했습니다.');
        _cleanupConnection();
      }, onError: (e) {
        _log('❌ 스트림 에러: $e');
        _cleanupConnection();
      });

      _connected = true;
      _connecting = false;
      _stateCtrl.add(_connected);
      _log('✅ 연결 완료');
    } catch (e) {
      _log('❌ 연결 실패: $e');
      _connecting = false;
      _connected = false;
      _stateCtrl.add(_connected);
    }
  }

  Future<void> _handleBinary(Uint8List bytes) async {
    _log('📦 바이너리 수신: ${bytes.length} bytes');
    final ts = DateTime.now().millisecondsSinceEpoch;

    if (_looksLikeWav(bytes)) {
      final path = await _saveBytes(bytes, 'ws_output_$ts.wav');
      lastWavPath = path;
      _log('💾 WAV 저장: $path');
      _wavPathCtrl.add(path);
    } else if (_looksLikeMp4M4a(bytes)) {
      final path = await _saveBytes(bytes, 'ws_input_$ts.m4a');
      lastInputAudioPath = path;
      _log('💾 M4A(추정) 저장: $path');
      _m4aPathCtrl.add(path);
    } else {
      final path = await _saveBytes(bytes, 'ws_raw_$ts.bin');
      _log('💾 알 수 없는 바이너리 저장: $path');
    }
  }

  Future<void> playLastWav() async {
    if (lastWavPath == null) {
      _log('⚠️ WAV 파일이 아직 없습니다.');
      return;
    }
    try {
      _log('▶️ 재생 시작: $lastWavPath');
      await _player.stop();
      await _player.play(DeviceFileSource(lastWavPath!));
    } catch (e) {
      _log('❌ 재생 실패: $e');
    }
  }

  void disconnect() {
    if (!_connected && !_connecting) return;
    _log('🔌 수동 종료');
    _cleanupConnection();
  }

  void _cleanupConnection() {
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
    _connected = false;
    _connecting = false;
    _stateCtrl.add(_connected);
  }

  Future<void> dispose() async {
    disconnect();
    await _player.dispose();
    await _logCtrl.close();
    await _textCtrl.close();
    await _m4aPathCtrl.close();
    await _wavPathCtrl.close();
    await _stateCtrl.close();
  }
}

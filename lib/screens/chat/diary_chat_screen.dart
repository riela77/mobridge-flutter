import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:sodam/global.dart';
import 'package:sodam/models/login_data.dart';
import 'package:sodam/pallete.dart';
import 'package:sodam/screens/chat/bubble.dart';

class DiaryChatScreen extends StatefulWidget {
  const DiaryChatScreen({super.key});

  @override
  State<DiaryChatScreen> createState() => _DiaryChatScreenState();
}

class _DiaryChatScreenState extends State<DiaryChatScreen> {
  // ====== UI / 상태 ======
  final scrollController = ScrollController();
  bool isInputVisible = true;

  List<Map<String, dynamic>> chatList = [
    {"text": "안녕하세요! 길게 눌러 말씀하시면 음성으로 대화해요 🎙️", "isUser": false},
  ];

  // ====== 녹음 / 재생 ======
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  final AudioPlayer _localPlayer = AudioPlayer(); // 내 녹음 테스트 재생
  final AudioPlayer _ttsPlayer = AudioPlayer();   // 서버 TTS 자동 재생
  bool _isRecording = false;
  String? _recordingPath;

  // ====== WebSocket (Provider 없이 내부에서 관리) ======
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _keepAlive;          // ping
  bool _connected = false;
  bool _autoReconnect = true;
  int _reconnectAttempt = 0;

  // 요구한 접속 URL (고정)
  static const String wsUrl = 'ws://180.80.107.6:3344/ws/diary';

  @override
  void initState() {
    super.initState();
    _initRecorder();
    _connect();        // 웹소켓 연결
    _startSession();   // (옵션) 세션 시작 알림
  }

  // ====== 녹음 초기화 ======
  Future<void> _initRecorder() async {
    var status = await Permission.microphone.status;
    if (!status.isGranted) status = await Permission.microphone.request();
    if (!status.isGranted) {
      _pushSystem("마이크 권한이 없습니다. 설정에서 허용해 주세요.");
      return;
    }
    try {
      await _recorder.openRecorder();
    } catch (e) {
      _pushSystem("녹음 장치 초기화 실패: $e");
    }
  }

  // ====== WebSocket 연결 ======
  void _connect() {
    // 정리
    _keepAlive?.cancel();
    _sub?.cancel();
    _channel?.sink.close();

    setState(() => _connected = false);

    try {
      final ch = WebSocketChannel.connect(Uri.parse(wsUrl));
      _channel = ch;

      _sub = ch.stream.listen(
            (event) => _onIncoming(event),
        onError: (e) {
          _pushSystem('WS error: $e');
          _setDisconnected();
          _scheduleReconnect();
        },
        onDone: () {
          _pushSystem('WS closed');
          _setDisconnected();
          _scheduleReconnect();
        },
        cancelOnError: false,
      );

      // 1초 내 이벤트 없어도 일단 연결로 표기
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted && !_connected) setState(() => _connected = true);
      });

      // keep-alive ping
      _keepAlive = Timer.periodic(const Duration(seconds: 25), (_) {
        _sendJson({"type": "ping", "from": "flutter"});
      });

      _reconnectAttempt = 0;
      _pushSystem('WS connecting...');
    } catch (e) {
      _pushSystem('Connect exception: $e');
      _setDisconnected();
      _scheduleReconnect();
    }
  }

  void _setDisconnected() {
    if (!mounted) return;
    setState(() => _connected = false);
  }

  void _scheduleReconnect() {
    if (!_autoReconnect) return;
    _reconnectAttempt++;
    final delay = Duration(seconds: (2 * _reconnectAttempt).clamp(2, 10));
    _pushSystem('Reconnecting in ${delay.inSeconds}s...');
    Future.delayed(delay, () {
      if (mounted && _autoReconnect) _connect();
    });
  }

  // ====== (옵션) 세션 시작 알림 ======
  void _startSession() {
    // LoginDataProvider를 쓰고 있으면 token을 싣고 시작
    String? token;
    try {
      token = Provider.of<LoginDataProvider>(context, listen: false).loginData?.token;
    } catch (_) {}
    _sendJson({"type": "startConversation", "token": token, "sessionId": null});
  }

  // ====== 수신 처리 ======
  // ====== 수신 처리 ======
  void _onIncoming(dynamic event) async {
    if (!mounted) return;
    setState(() => _connected = true);

    // 1) 바이너리 프레임이면: 곧바로 오디오로 재생 (백업 경로)
    if (event is Uint8List) {
      try {
        await _ttsPlayer.play(BytesSource(event)); // WAV/PCM 가정
        _pushSystem("🔊 바이너리 오디오 수신 & 재생 (${event.length} bytes)");
      } catch (e) {
        _pushSystem("바이너리 재생 실패: $e");
      }
      return;
    }

    // 2) 문자열이면: JSON 파싱 시도
    final raw = (event is String) ? event : event.toString();
    Map<String, dynamic>? obj;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) obj = decoded;
    } catch (_) {
      // JSON 아니면 원문 표시
      _pushChat(raw, isUser: false);
      return;
    }

    if (obj == null) {
      _pushChat(raw, isUser: false);
      return;
    }

    final type = (obj['type'] ?? '').toString();

    // 2-1) 서버 ACK/정보
    if (type == 'audio_ack') {
      final len = obj['bytes_len']?.toString() ?? '?';
      _pushSystem("서버 수신 OK (bytes=$len)");
      return;
    }
    if (type == 'warn' || type == 'error' || type == 'ack' || type == 'pong' || type == 'timeout') {
      _pushSystem(obj['detail']?.toString() ?? type);
      return;
    }

    // 2-2) 우리가 쓰는 표준 포맷(텍스트 + 선택적 오디오)
    if (type == 'text') {
      final replyText = (obj['userText'] ?? obj['text'] ?? '').toString();
      final transcript = (obj['transcript'] ?? '').toString();
      final audioB64 = obj['audioBytes'];

      if (replyText.isNotEmpty) _pushChat(replyText, isUser: false);
      if (transcript.isNotEmpty) _pushChat("🗣️ 인식: $transcript", isUser: true);

      if (audioB64 is String && audioB64.isNotEmpty) {
        try {
          final bytes = base64Decode(audioB64);
          await _ttsPlayer.play(BytesSource(bytes));
        } catch (e) {
          _pushSystem("TTS 재생 실패: $e");
        }
      }
      return;
    }

    // 2-3) 오디오가 별도 프레임으로 오는 경우(JSON+base64)
    if (type == 'audio_b64') {
      final b64 = (obj['audioBytes'] ?? '').toString();
      if (b64.isEmpty) {
        _pushSystem("audio_b64 수신: payload 비어있음");
        return;
      }
      try {
        final bytes = base64Decode(b64);
        await _ttsPlayer.play(BytesSource(bytes)); // WAV 가정
      } catch (e) {
        _pushSystem("audio_b64 재생 실패: $e");
      }
      return;
    }

    // 2-4) 호환 포맷
    if (type == 'response') {
      if (obj['gptText'] != null) _pushChat(obj['gptText'].toString(), isUser: false);
      if (obj['userText'] != null && obj['userText'] != "...") {
        _pushChat(obj['userText'].toString(), isUser: true);
      }
      return;
    }

    // 2-5) 기타
    _pushSystem("알 수 없는 타입: $type\n$raw");
  }


  // ====== 전송 헬퍼 ======
  void _sendJson(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (e) {
      _pushSystem("WS send error: $e");
    }
  }

  void _sendBinary(Uint8List bytes) {
    try {
      _channel?.sink.add(bytes);
    } catch (e) {
      _pushSystem("WS binary send error: $e");
    }
  }

  // ====== 녹음 시작/정지 & 전송 ======
  Future<void> _startRecording() async {
    try {
      var mic = await Permission.microphone.status;
      if (!mic.isGranted) mic = await Permission.microphone.request();
      if (!mic.isGranted) {
        _pushSystem("마이크 권한이 없습니다.");
        return;
      }

      final dir = await getTemporaryDirectory();
      _recordingPath = '${dir.path}/ws_audio_${DateTime.now().millisecondsSinceEpoch}.wav';

      // WAV(PCM16), 16kHz, 모노 — 서버 RIFF 체크/Whisper에 맞춤
      await _recorder.startRecorder(
        toFile: _recordingPath,
        codec: Codec.pcm16WAV,
        sampleRate: 16000,
        numChannels: 1,
      );

      setState(() => _isRecording = true);
    } catch (e) {
      _pushSystem("녹음 시작 실패: $e");
    }
  }

  Future<void> _stopRecordingAndSend() async {
    try {
      await _recorder.stopRecorder();
      setState(() => _isRecording = false);

      if (_recordingPath == null) return;

      // (선택) 내가 방금 녹음한 파일 로컬 재생
      try {
        await _localPlayer.play(DeviceFileSource(_recordingPath!));
      } catch (_) {}

      if (!_connected) {
        _pushSystem("WebSocket 미연결");
        return;
      }

      // ✅ 변경: WAV 바이너리를 base64로 인코드하여 JSON 전송
      final bytes = await File(_recordingPath!).readAsBytes();
      final b64 = base64Encode(bytes);

      _sendJson({
        "type": "audio_b64",
        "from": "flutter",
        "format": "wav",        // 서버/LLM이 참고하도록 포맷 명시
        "audioBytes": b64,
      });

      _pushSystem("🎤 오디오 전송 완료 (base64, ${bytes.length} bytes)");
    } catch (e) {
      _pushSystem("녹음 종료/전송 실패: $e");
    }
  }


  // ====== 채팅 리스트 유틸 ======
  void _pushChat(String text, {required bool isUser}) {
    setState(() {
      chatList.add({"text": text, "isUser": isUser});
    });
    _scrollToBottom();
  }

  void _pushSystem(String text) {
    setState(() {
      chatList.add({"text": text, "isUser": false});
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cLabel = _connected ? 'Connected' : 'Disconnected';
    final cColor = _connected ? Colors.green : Colors.red;

    return Scaffold(
      backgroundColor: Pallete.mainWhite,
      appBar: AppBar(
        backgroundColor: Pallete.mainWhite,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            Container(
              width: 50, height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                color: const Color(0xFFCDDEF8),
              ),
              child: ClipOval(child: Image.asset('lib/assets/images/sodam.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 15),
            const Text("모비", style: TextStyle(fontSize: 20, fontFamily: "IBMPlexSansKRBold")),
            const Spacer(),
            Icon(Icons.circle, size: 10, color: cColor),
            const SizedBox(width: 6),
            Text(cLabel, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 8),
            IconButton(
              tooltip: '재연결',
              onPressed: _connect,
              icon: const Icon(Icons.refresh, size: 20),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: chatList.length,
              itemBuilder: (context, i) => Bubble(chat: chatList[i]),
            ),
          ),
          if (isInputVisible)
            Container(
              color: Colors.transparent,
              padding: const EdgeInsets.all(5.0),
              child: ElevatedButton(
                onPressed: () {
                  if (_isRecording) {
                    _stopRecordingAndSend();
                  } else {
                    _startRecording();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isRecording
                      ? const Color.fromARGB(255, 40, 0, 46)
                      : Pallete.mainBlue,
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(1),
                ),
                child: Image.asset("lib/assets/images/voice.png", width: 80, height: 80),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _autoReconnect = false;
    _keepAlive?.cancel();
    _sub?.cancel();
    _channel?.sink.close();

    _recorder.stopRecorder();
    _localPlayer.dispose();
    _ttsPlayer.dispose();
    super.dispose();
  }
}

// import 'dart:async';
// import 'dart:convert';
// import 'dart:typed_data';
// import 'dart:io';
//
// import 'package:flutter/material.dart';
// import 'package:web_socket_channel/web_socket_channel.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:audioplayers/audioplayers.dart';
//
// void main() => runApp(const WebSocketTestApp());
//
// class WebSocketTestApp extends StatelessWidget {
//   const WebSocketTestApp({super.key});
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'WS Text & WAV Tester',
//       theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
//       home: const WebSocketTesterPage(),
//       debugShowCheckedModeBanner: false,
//     );
//   }
// }
//
// class WebSocketTesterPage extends StatefulWidget {
//   const WebSocketTesterPage({super.key});
//   @override
//   State<WebSocketTesterPage> createState() => _WebSocketTesterPageState();
// }
//
// class _WebSocketTesterPageState extends State<WebSocketTesterPage> {
//   final TextEditingController _urlCtrl =
//   TextEditingController(text: 'ws://180.80.107.6:3344/ws/diary');
//
//   WebSocketChannel? _channel;
//   StreamSubscription? _sub;
//   bool _connecting = false;
//   bool _connected = false;
//
//   final List<String> _logs = [];
//   String? _lastText;
//   String? _lastInputAudioPath; // m4a
//   String? _lastWavPath;        // wav
//   Uint8List? _lastWavBytes;
//
//   final _player = AudioPlayer();
//
//   void _log(String msg) {
//     setState(() {
//       final ts = DateTime.now().toIso8601String().substring(11, 19);
//       _logs.insert(0, "[$ts] $msg");
//     });
//   }
//
//   Future<String> _saveBytes(Uint8List bytes, String filename) async {
//     final dir = await getTemporaryDirectory();
//     final file = File('${dir.path}/$filename');
//     await file.writeAsBytes(bytes, flush: true);
//     return file.path;
//   }
//
//   bool _looksLikeWav(Uint8List b) {
//     if (b.lengthInBytes < 12) return false;
//     return String.fromCharCodes(b.sublist(0, 4)) == 'RIFF';
//   }
//
//   bool _looksLikeMp4M4a(Uint8List b) {
//     if (b.lengthInBytes < 12) return false;
//     final s1 = ascii.decode(b.sublist(4, 8), allowInvalid: true);
//     final s2 = ascii.decode(b.sublist(8, 12), allowInvalid: true);
//     return s1 == 'ftyp' || s2 == 'ftyp';
//   }
//
//   Future<void> _connect() async {
//     if (_connected || _connecting) return;
//     final url = _urlCtrl.text.trim();
//     if (url.isEmpty) {
//       _log('❌ URL이 비어있습니다.');
//       return;
//     }
//     setState(() => _connecting = true);
//
//     try {
//       _channel = WebSocketChannel.connect(Uri.parse(url));
//       _log('🔌 연결 시도: $url');
//
//       // web_socket_channel >=2.3.0 에서 지원: 연결 준비 완료 대기 (옵션)
//       try { await _channel!.ready; } catch (_) {}
//
//       _sub = _channel!.stream.listen((event) async {
//         if (event is String) {
//           _log('📨 텍스트 수신: $event');
//           try {
//             final obj = jsonDecode(event);
//             if (obj is Map) {
//               _lastText = obj['userText']?.toString();
//               _log('➡️ JSON OK | type=${obj['type']}, userText="${_lastText ?? ''}"');
//             } else {
//               _lastText = event;
//             }
//           } catch (_) {
//             _lastText = event;
//           }
//           setState(() {});
//         } else if (event is List<int>) {
//           final bytes = Uint8List.fromList(event);
//           await _handleBinary(bytes);
//         } else if (event is ByteBuffer) {
//           final bytes = Uint8List.view(event);
//           await _handleBinary(bytes);
//         } else {
//           _log('❓ 알 수 없는 이벤트 타입: ${event.runtimeType}');
//         }
//       }, onDone: () {
//         _log('🔌 서버가 연결을 종료했습니다.');
//         _cleanupConnection();
//       }, onError: (e) {
//         _log('❌ 스트림 에러: $e');
//         _cleanupConnection();
//       });
//
//       setState(() {
//         _connected = true;
//         _connecting = false;
//       });
//       _log('✅ 연결 완료');
//     } catch (e) {
//       _log('❌ 연결 실패: $e');
//       setState(() {
//         _connecting = false;
//         _connected = false;
//       });
//     }
//   }
//
//   Future<void> _handleBinary(Uint8List bytes) async {
//     _log('📦 바이너리 수신: ${bytes.length} bytes');
//     final ts = DateTime.now().millisecondsSinceEpoch;
//     if (_looksLikeWav(bytes)) {
//       final path = await _saveBytes(bytes, 'ws_output_$ts.wav');
//       _lastWavPath = path;
//       _lastWavBytes = bytes;
//       _log('💾 WAV 저장: $path');
//     } else if (_looksLikeMp4M4a(bytes)) {
//       final path = await _saveBytes(bytes, 'ws_input_$ts.m4a');
//       _lastInputAudioPath = path;
//       _log('💾 M4A(추정) 저장: $path');
//     } else {
//       final path = await _saveBytes(bytes, 'ws_raw_$ts.bin');
//       _log('💾 알 수 없는 바이너리 저장: $path');
//     }
//     setState(() {});
//   }
//
//   void _cleanupConnection() {
//     _sub?.cancel();
//     _sub = null;
//     _channel?.sink.close();
//     _channel = null;
//     setState(() {
//       _connected = false;
//       _connecting = false;
//     });
//   }
//
//   void _disconnect() {
//     if (!_connected && !_connecting) return;
//     _log('🔌 수동 종료');
//     _cleanupConnection();
//   }
//
//   Future<void> _playLastWav() async {
//     if (_lastWavPath == null) {
//       _log('⚠️ WAV 파일이 아직 없습니다.');
//       return;
//     }
//     try {
//       _log('▶️ 재생 시작: $_lastWavPath');
//       await _player.stop();
//       await _player.play(DeviceFileSource(_lastWavPath!));
//     } catch (e) {
//       _log('❌ 재생 실패: $e');
//     }
//   }
//
//   @override
//   void dispose() {
//     _disconnect();
//     _player.dispose();
//     _urlCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final stateText = _connecting ? '연결 중...' : _connected ? '연결됨' : '연결 안 됨';
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('WS Text & WAV Tester'),
//         actions: [
//           IconButton(
//             onPressed: _connected ? _disconnect : _connect,
//             icon: Icon(_connected ? Icons.link_off : Icons.link),
//             tooltip: _connected ? 'Disconnect' : 'Connect',
//           ),
//         ],
//       ),
//       body: Column(
//         children: [
//           // URL & Connect
//           Padding(
//             padding: const EdgeInsets.all(12.0),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _urlCtrl,
//                     decoration: const InputDecoration(
//                       labelText: 'WebSocket URL',
//                       hintText: 'ws://host:port/path',
//                       border: OutlineInputBorder(),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 ElevatedButton.icon(
//                   onPressed: _connected ? _disconnect : _connect,
//                   icon: Icon(_connected ? Icons.link_off : Icons.link),
//                   label: Text(_connected ? 'Disconnect' : 'Connect'),
//                 ),
//               ],
//             ),
//           ),
//
//           // Status + Play
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 12.0),
//             child: Row(
//               children: [
//                 Chip(
//                   label: Text(stateText),
//                   avatar: Icon(
//                     _connected
//                         ? Icons.check_circle
//                         : _connecting
//                         ? Icons.sync
//                         : Icons.cancel,
//                     color: _connected
//                         ? Colors.green
//                         : _connecting
//                         ? Colors.orange
//                         : Colors.red,
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 if (_lastWavPath != null)
//                   ElevatedButton.icon(
//                     onPressed: _playLastWav,
//                     icon: const Icon(Icons.play_arrow),
//                     label: const Text('마지막 WAV 재생'),
//                   ),
//               ],
//             ),
//           ),
//
//           // Previews
//           Padding(
//             padding: const EdgeInsets.all(12),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text('마지막 수신 텍스트:', style: TextStyle(fontWeight: FontWeight.bold)),
//                 Container(
//                   width: double.infinity,
//                   padding: const EdgeInsets.all(12),
//                   margin: const EdgeInsets.only(top: 8),
//                   decoration: BoxDecoration(
//                     border: Border.all(color: Colors.black12),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Text(_lastText ?? '—'),
//                 ),
//                 const SizedBox(height: 12),
//                 Text('입력 오디오(M4A): ${_lastInputAudioPath ?? '—'}'),
//                 const SizedBox(height: 4),
//                 Text('출력 오디오(WAV): ${_lastWavPath ?? '—'}'),
//               ],
//             ),
//           ),
//
//           const Divider(height: 1),
//
//           // Logs
//           Expanded(
//             child: ListView.builder(
//               reverse: true,
//               padding: const EdgeInsets.all(12),
//               itemCount: _logs.length,
//               itemBuilder: (context, i) => Text(_logs[i]),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

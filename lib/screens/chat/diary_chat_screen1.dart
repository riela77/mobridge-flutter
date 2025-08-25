import 'dart:convert';
import 'dart:io'; // Add this import for file handling
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart'; // Import the package
import 'package:path_provider/path_provider.dart'; // For getting the temporary directory
import 'package:provider/provider.dart';
import 'package:sodam/global.dart';
import 'package:sodam/models/login_data.dart';
import 'package:sodam/pallete.dart';
import 'package:sodam/screens/chat/bubble.dart';
import 'package:sodam/screens/chat/websocket_provider.dart';
import 'package:permission_handler/permission_handler.dart'; //마이크 권한 허용

class DiaryChatScreen extends StatefulWidget {
  const DiaryChatScreen({super.key});

  @override
  State<DiaryChatScreen> createState() => _DiaryChatScreenState();
}

class _DiaryChatScreenState extends State<DiaryChatScreen> {
  final scrollController = ScrollController();
  bool isInputVisible = true;
  // ▼▼▼ 여기에 예시 데이터 추가 ▼▼▼
  List<Map<String, dynamic>> chatList = [
    {"text": "안녕하세요! 오늘은 기분이 어떠세요?", "isUser": false},
    {"text": "안녕 모비야.. 오늘 배가 좀 아픈거같아..", "isUser": true},
    {"text": "ㅜㅜ 길동님. 배가 아프시군요. 배가 아픈 이유는 다양할 수 있어요. 일반적인 원인으로는 다음과 같은 증상이 있어요", "isUser": false},
    {"text": "아무래도 병원에 가야될거같아. 인근 병원 찾아줘", "isUser": true},
    {"text": "네. 길동님 \n 길동님 현재 위치에서 제일 가까운 병원 3 곳 추천해드릴까요?", "isUser": false},
    {"text": "그래. 내일 영종도 병원 방문해야겠어. DRT예약 도와줘", "isUser": true},
    {"text": "네 길동님. 내일 영종도 방면 DRT 몇시 쯤 출발하고 싶으신가요? 해당 경로의 DRT운행 시간을 알려드릴게요", "isUser": false},
    {"text": "내일 타는 DRT 경로 알려줘", "isUser": true},
    {"text": "네, 내일 길동님 탑승하시는 DRT경로는 아래와 같아요 \n탑승지:인천역\n경유지1: 신시모도\n도착지: 장봉도\n더 궁금하신 내용이 있으실까요?", "isUser": false},];
  // ▲▲▲ 예시 데이터 추가 완료 ▲▲▲

  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  bool _isRecording = false;
  String? _recordingPath; // Declare a variable to hold the recording path
  // Store the listener function
  late void Function() _webSocketListener;
  late WebSocketProvider webSocketProvider;
  @override
  void initState() {
    super.initState();
    webSocketProvider = Provider.of<WebSocketProvider>(context, listen: false);
    _startConversation();
    _initializeRecorder();
  }

  Future<void> _initializeRecorder() async {
    var status = await Permission.microphone.status; //마이크 권한 췍
    if (!status.isGranted) {
      status = await Permission.microphone.request();
    }

    if (status.isGranted) {
      try {
        await _recorder.openRecorder();
      } catch (e) {
        print("Error opening recorder: $e");
      }
    } else {
      print("Microphone permission denied.");
    }
  }

  Future<void> _startConversation() async {
    print("startConversation 호출됨");
    final loginDataProvider =
        Provider.of<LoginDataProvider>(context, listen: false);
    final token = loginDataProvider.loginData?.token;
    print("token: $token");

    webSocketProvider.connect('ws://${Global.ipAddr}:3000/ws/diary');
    print("연결2");

    webSocketProvider.listen();

    _webSocketListener = () {
      print("리스너 연결");
      final incomingMessage = webSocketProvider.lastReceivedMessage;
      print("응답 수신됨 : $incomingMessage");
      if (incomingMessage != null) {
        final responseData = jsonDecode(incomingMessage);
        if (responseData['type'] == 'response') {
          if (mounted) {
            setState(() {
              if (responseData.containsKey('gptText')) {
                chatList
                    .add({"text": responseData['gptText'], "isUser": false});
              }
              if (responseData.containsKey('userText') &&
                  responseData['userText'] != "...") {
                chatList
                    .add({"text": responseData['userText'], "isUser": true});
              }

              print("Updated chatList: $chatList");
              _scrollToBottom();
            });
          }
        } else {
          print("error: response 처리 실패");
        }
      }
    };
    webSocketProvider.addListener(_webSocketListener);

    final requestMessage = jsonEncode({
      "type": "startConversation",
      "token": token,
      "sessionId": null,
    });

    webSocketProvider.sendStartMessage(requestMessage);
    print("요청 메시지 전송됨 $requestMessage");
  }

  Future<void> sendMessage(String audioFilePath) async {
    if (!webSocketProvider.checkConnection()) {
      print("WebSocket is not connected!");
      return;
    }
    print("audiobyte 보내기:");

    final audioBytes = await File(audioFilePath).readAsBytes();

    print("message 사용자가 전송 :");

    webSocketProvider.sendMessageAsBinary(audioBytes);
  }

  Future<void> startRecording() async {
    var status = await Permission.microphone.status;
    if (!status.isGranted) {
      status = await Permission.microphone.request();
    }

    if (status.isGranted) {
      try {
        _recordingPath = await getTemporaryDirectory()
            .then((dir) => '${dir.path}/audio.wav');
        await _recorder.startRecorder(toFile: _recordingPath);
        setState(() {
          _isRecording = true;
        });
      } catch (e) {
        print("Error starting recorder: $e");
      }
    } else {
      print("Microphone permission denied.");
    }
  }

  Future<String?> stopRecording() async {
    try {
      await _recorder.stopRecorder();
      setState(() {
        _isRecording = false;
      });
      return _recordingPath;
    } catch (e) {
      print("Error stopping recorder: $e");
      return null;
    }
  }

  //가장 최근 보내진 채팅으로 스크롤되게
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.mainWhite,
      appBar: AppBar(
        backgroundColor: Pallete.mainWhite,
        scrolledUnderElevation: 0,
        title: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    color: const Color(0xFFCDDEF8),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'lib/assets/images/sodam.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                const Text(
                  "모비",
                  style: TextStyle(
                    fontSize: 20,
                    fontFamily: "IBMPlexSansKRBold",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
          ],
        ),
      ),
      body: Consumer<WebSocketProvider>(
        builder: (context, webSocketProvider, child) {
          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: chatList.length,
                  itemBuilder: (context, index) {
                    return Bubble(chat: chatList[index]);
                  },
                ),
              ),
              if (isInputVisible)
                Container(
                  color: Colors.transparent,
                  padding: const EdgeInsets.all(5.0),
                  child: ElevatedButton(
                    onPressed: () {
                      print("버튼이 클릭됨");
                      if (_isRecording) {
                        stopRecording().then((path) {
                          if (path != null) {
                            sendMessage(path); // Send the recorded audio
                          }
                        });
                      } else {
                        startRecording();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isRecording
                          ? const Color.fromARGB(255, 40, 0, 46)
                          : Pallete.mainBlue,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(1),
                    ),
                    child: Image.asset(
                      "lib/assets/images/voice.png",
                      width: 80,
                      height: 80,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    webSocketProvider.removeListener(_webSocketListener); // 리스너 제거
    _recorder.stopRecorder(); // Close the audio session when disposing
    super.dispose();
  }
}

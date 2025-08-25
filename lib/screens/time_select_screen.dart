import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:day_night_time_picker/day_night_time_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:sodam/camera/main_screen3.dart';
import 'package:sodam/global.dart';
import 'package:sodam/models/login_data.dart';
import 'package:sodam/pallete.dart';
import 'package:http/http.dart' as http;
import 'package:sodam/screens/main_screen.dart';

class TimeSelectScreen extends StatefulWidget {
  const TimeSelectScreen({super.key});

  @override
  State<TimeSelectScreen> createState() => _TimeSelectScreenState();
}

class _TimeSelectScreenState extends State<TimeSelectScreen> {
  Time _time = Time.fromTimeOfDay(TimeOfDay.now(), 0); // 현재 시간을 기본 값으로 설정

  void onTimeChanged(Time newTime) {
    setState(() {
      _time = newTime; // 시간 업데이트
    });
  }

  Future<void> requestNotificationPermission() async {
    PermissionStatus status = await Permission.notification.status;
    if (!status.isGranted) {
      //알림 권한 허용
      await Permission.notification.request();
    }
  }

  //알림 설정이랑 기기 토큰 전송
  Future<void> sendTimeToBackend(Time time) async {
    //알림 권한 확인
    requestNotificationPermission();

    //기기 토큰
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    String? deviceToken = await messaging.getToken();
    print("FCM 토큰: $deviceToken");

    //token 가져오기
    final loginDataProvider =
    Provider.of<LoginDataProvider>(context, listen: false);
    final token = loginDataProvider.loginData?.token;
    print("token $token");
    final url = Uri.parse(
        'http://${Global.ipAddr}:3000/api/alarms/update-time'); // 백엔드 URL
    final body = jsonEncode({
      "hour": time.hour,
      "minute": time.minute,
      "deviceTokens": deviceToken,
    });
    print("encoded!!!!!!! $body");

    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: body,
      );

      if (response.statusCode == 200) {
        // 성공적으로 전송됨
        print('Time successfully sent to backend');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const MainScreen3(), // ✅ isGuardian 제거
          ),
        );
      } else {
        // 오류 발생
        print('Failed to send time: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('Error sending time: $e');
    }
  }

  void _showTimePicker() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            "시간 설정 방법 :",
            style: TextStyle(
              color: Colors.black,
              fontSize: 25,
              fontFamily: "IBMPlexSansKRRegular",
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "원하는 시간(분)을 선택한 후, 아래의 스크롤을 넘겨 시간을 설정해주세요.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 25,
                  fontFamily: "IBMPlexSansKRRegular",
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(); // 다이얼로그 닫기
                  Navigator.of(context).push(
                    showPicker(
                      context: context,
                      value: _time,
                      sunrise: const TimeOfDay(hour: 5, minute: 0),
                      sunset: const TimeOfDay(hour: 18, minute: 30),
                      duskSpanInMinutes: 60,
                      onChange: onTimeChanged,
                      onChangeDateTime: (DateTime dateTime) {
                        sendTimeToBackend(_time); // 확인 시 API 호출
                      },
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  backgroundColor: Pallete.mainBlue,
                  padding: const EdgeInsets.symmetric(
                      vertical: 15, horizontal: 45),
                ),
                child: const Text(
                  "네, 알겠습니다",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontFamily: "IBMPlexSansKRRegular",
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const SizedBox(height: 110),
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                children: [
                  TextSpan(
                    text: "소담이는 ",
                    style: TextStyle(
                      fontSize: 25,
                      fontFamily: "IBMPlexSansKRRegular",
                      color: Pallete.mainBlack,
                    ),
                  ),
                  TextSpan(
                    text: "매일 알림을 보내\n",
                    style: TextStyle(
                      fontSize: 25,
                      fontFamily: "IBMPlexSansKRBold",
                      color: Pallete.mainBlue,
                    ),
                  ),
                  TextSpan(
                    text: "대화 시간을 알려드릴거에요!\n",
                    style: TextStyle(
                      fontSize: 25,
                      fontFamily: "IBMPlexSansKRRegular",
                      color: Pallete.mainBlack,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "아래의 버튼을 눌러\n대화를 원하는 시간을\n설정해주세요.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 38,
                fontFamily: "IBMPlexSansKRRegular",
                color: Colors.black,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 50),
            TextButton(
              onPressed: _showTimePicker,
              style: TextButton.styleFrom(
                backgroundColor: Pallete.mainBlue,
                padding: const EdgeInsets.symmetric(
                    vertical: 15, horizontal: 45),
              ),
              child: const Text(
                "시간 설정하기",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 35,
                  fontFamily: "IBMPlexSansKRRegular",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

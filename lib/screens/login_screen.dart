import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:sodam/camera/main_screen3.dart';
import 'package:sodam/models/login_data.dart';
import 'package:sodam/global.dart';
import 'package:sodam/pallete.dart';
import 'package:sodam/screens/time_select_screen.dart';
import 'package:sodam/widgets/login_input_container.dart';
import 'package:sodam/widgets/move_to_membership_button.dart';
import 'package:http/http.dart' as http;

import '../camera/face_login_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  TextEditingController idController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  String? userInfo = "";
  static const storage = FlutterSecureStorage();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _asyncMethod();
    });
  }

  _asyncMethod() async {
    userInfo = await storage.read(key: "login");
    print("유저정보읽기$userInfo");

    if (userInfo != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const MainScreen3(),
        ),
      );
    }
  }

  // 로그인 버튼 누르면 실행
  Future<void> loginAction(String id, String password) async {
    if (id.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('아이디와 비밀번호를 입력해주세요.')),
      );
      return;
    }

    try {
      // 서버에 로그인 요청
      final uri = Uri.parse('http://서버주소:포트/api/login'); // 서버 주소 & 포트
      final response = await http.post(
        uri,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'id': id,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        // 로그인 성공 시 서버에서 사용자 정보 반환
        final data = jsonDecode(response.body);

        // FlutterSecureStorage에 로그인 정보 저장
        await storage.write(key: "login", value: jsonEncode(data));

        // 다음 화면으로 이동
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen3()),
        );
      } else if (response.statusCode == 401) {
        // 로그인 실패 (아이디/비밀번호 불일치)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('아이디 또는 비밀번호가 올바르지 않습니다.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('서버 오류: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('로그인 중 오류 발생: $e')),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Pallete.mainWhite,
      appBar: AppBar(
        backgroundColor: Pallete.mainWhite,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Pallete.mainBlack),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const FaceLoginScreen()),
            );
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.only(left: 15),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "안녕하세요, 모비에요!",
                    style: TextStyle(
                      color: Pallete.mainBlack,
                      fontFamily: "IBMPlexSansKRBold",
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 15),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "다시 만나 반가워요 :)",
                    style: TextStyle(
                      color: Pallete.mainBlack,
                      fontFamily: "IBMPlexSansKRBold",
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
              SizedBox(height: screenHeight * 0.1),
              const Padding(
                padding: EdgeInsets.only(left: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '아이디',
                    style: TextStyle(
                      fontSize: 22,
                      fontFamily: "IBMPlexSansKRRegular",
                      color: Pallete.mainBlack,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              LoginInputContainer(
                width: 220,
                height: 60,
                controller: idController,
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.only(left: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '비밀번호',
                    style: TextStyle(
                      fontSize: 22,
                      fontFamily: "IBMPlexSansKRRegular",
                      color: Pallete.mainBlack,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              LoginInputContainer(
                width: 220,
                height: 60,
                controller: passwordController,
              ),
              const SizedBox(height: 50),
              SizedBox(
                width: screenWidth * 0.9,
                height: 59,
                child: ElevatedButton(
                  onPressed: () async {
                    await loginAction(
                      idController.text,
                      passwordController.text,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Pallete.mainBlack,
                    backgroundColor: Pallete.mainBlue,
                    padding: const EdgeInsets.symmetric(
                        vertical: 8, horizontal: 55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    '로그인',
                    style: TextStyle(
                      color: Pallete.mainWhite,
                      fontSize: 20,
                      fontFamily: 'IBMPlexSansKRBold',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "아직 계정이 없으신가요?",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 17,
                      ),
                    ),
                    SizedBox(width: 10),
                    MoveToMembershipButton(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

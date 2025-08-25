import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sodam/camera/main_screen3.dart';
import 'package:sodam/global.dart';
import 'package:sodam/models/elderly_data.dart';
import 'package:sodam/pallete.dart';
import 'package:sodam/camera/face_login_screen.dart';
import 'package:sodam/screens/elderly_signin/widgets/signin_elderly_input_container.dart';
import 'package:sodam/screens/time_select_screen.dart';
import 'package:http/http.dart' as http;

// 추가 import (빠져있던 부분)
import 'package:sodam/widgets/birthday_input_widget.dart';
import 'package:sodam/widgets/membership_input_container.dart';
import 'package:sodam/widgets/membership_next_button.dart';

class SigninElderlyPhoneScreen extends StatefulWidget {
  final ElderlyData data;

  const SigninElderlyPhoneScreen({super.key, required this.data});

  @override
  State<SigninElderlyPhoneScreen> createState() =>
      _SigninElderlyPhoneScreenState();
}

class _SigninElderlyPhoneScreenState extends State<SigninElderlyPhoneScreen> {
  final _yearController = TextEditingController();
  final _monthController = TextEditingController();
  final _dayController = TextEditingController();
  final _phoneController1 = TextEditingController();
  final _phoneController2 = TextEditingController();
  final _phoneController3 = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  void _onNextButtonPressed() async {
    if (_formKey.currentState!.validate()) {
      final year = _yearController.text;
      final month = _monthController.text;
      final day = _dayController.text;

      // 생년월일 문자열 조합
      final birthday = '$year-${month.padLeft(2, '0')}-${day.padLeft(2, '0')}';
      // 전화번호 문자열 조합
      final phoneNumber =
          '${_phoneController1.text}-${_phoneController2.text}-${_phoneController3.text}';

      // 기존 ElderlyData에 새 정보 추가 (required 필드 모두 포함)
      final updatedData = widget.data.copyWith(
        uuid: widget.data.uuid,
        name: widget.data.name,
        faceImagePath: widget.data.faceImagePath ??'',
        elderlyBirthday: birthday,
        elderlyPhone: phoneNumber,
      );

      try {
        final uri = Uri.parse('http://서버주소:포트/elderly_signup');
        final response = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'uuid': updatedData.uuid,
            'name': updatedData.name,
            'birthday': updatedData.elderlyBirthday,
            'phone': updatedData.elderlyPhone,
            'faceImagePath': updatedData.faceImagePath,
          }),
        );

        if (response.statusCode == 200) {
          // 회원가입 완료 알림
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('회원가입 완료!')),
          );

          // 잠시 대기 후 다음 화면으로 이동
          await Future.delayed(const Duration(seconds: 1));

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const FaceLoginScreen(),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('회원가입 실패: 서버 오류')),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('회원가입 실패: $e')),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Pallete.mainWhite,
      appBar: AppBar(
        backgroundColor: Pallete.mainWhite,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Center(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          RichText(
                            textAlign: TextAlign.center,
                            text: const TextSpan(
                              children: [
                                TextSpan(
                                  text: "사용자",
                                  style: TextStyle(
                                    fontSize: 50,
                                    fontFamily: "IBMPlexSansKRRegular",
                                    color: Pallete.mainBlue,
                                  ),
                                ),
                                TextSpan(
                                  text: "님의\n 생년월일과 전화번호를\n 입력해주세요.",
                                  style: TextStyle(
                                    fontSize: 30,
                                    fontFamily: "IBMPlexSansKRRegular",
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 15),
                          RichText(
                            textAlign: TextAlign.center,
                            text: const TextSpan(
                              children: [
                                TextSpan(
                                  text: "보호자 ",
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontFamily: "IBMPlexSansKRRegular",
                                    color: Colors.black,
                                  ),
                                ),
                                TextSpan(
                                  text: "계정과 연동",
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontFamily: "IBMPlexSansKRBold",
                                    color: Pallete.mainBlue,
                                  ),
                                ),
                                TextSpan(
                                  text: "하기 위해 필요해요.",
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontFamily: "IBMPlexSansKRRegular",
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // ===== 생년월일 입력 =====
                          Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.11),
                            child: const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "\n 생년월일",
                                style: TextStyle(
                                  color: Pallete.mainBlack,
                                  fontSize: 20,
                                  fontFamily: "IBMPlexSansKRRegular",
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          BirthdayInputWidget(
                            yearController: _yearController,
                            monthController: _monthController,
                            dayController: _dayController,
                          ),
                          const SizedBox(height: 20),
                          // ===== 전화번호 입력 =====
                          Padding(
                            padding: EdgeInsets.only(
                              left: screenWidth * 0.11,
                              bottom: 10,
                            ),
                            child: const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "전화번호",
                                style: TextStyle(
                                  color: Pallete.mainBlack,
                                  fontSize: 20,
                                  fontFamily: "IBMPlexSansKRRegular",
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.1),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 80,
                                  child: MembershipInputContainer(
                                    height: 40,
                                    controller: _phoneController1,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(3),
                                    ],
                                    validator: (value) {
                                      if (value == null ||
                                          value.isEmpty ||
                                          value.length != 3) {
                                        return '3자리 번호';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const Padding(
                                  padding:
                                  EdgeInsets.symmetric(horizontal: 7),
                                  child: Text(
                                    "-",
                                    style: TextStyle(
                                      color: Pallete.mainBlack,
                                      fontSize: 20,
                                      fontFamily: "IBMPlexSansKRRegular",
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 90,
                                  child: MembershipInputContainer(
                                    height: 40,
                                    controller: _phoneController2,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    validator: (value) {
                                      if (value == null ||
                                          value.isEmpty ||
                                          value.length != 4) {
                                        return '4자리 번호';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const Padding(
                                  padding:
                                  EdgeInsets.symmetric(horizontal: 7),
                                  child: Text(
                                    "-",
                                    style: TextStyle(
                                      color: Pallete.mainBlack,
                                      fontSize: 20,
                                      fontFamily: "IBMPlexSansKRRegular",
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 90,
                                  child: MembershipInputContainer(
                                    height: 40,
                                    controller: _phoneController3,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    validator: (value) {
                                      if (value == null ||
                                          value.isEmpty ||
                                          value.length != 4) {
                                        return '4자리 번호';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 20, top: 10),
            child: MembershipNextButton(
              onPressed: _onNextButtonPressed, // 이름 맞게 수정됨
            ),
          ),
        ],
      ),
    );
  }
}

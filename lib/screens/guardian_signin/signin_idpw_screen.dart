import 'package:flutter/material.dart';
import 'package:sodam/global.dart';
import 'package:sodam/models/guardian_data.dart';
import 'package:sodam/pallete.dart';
import 'package:sodam/screens/guardian_signin/signin_second_addinfo_screen.dart';
import 'package:sodam/widgets/membership_input_container.dart';
import 'package:sodam/widgets/membership_next_button.dart';

class SigninIdpwScreen extends StatefulWidget {
  final GuardianData data; // 데이터 전달용
  const SigninIdpwScreen({super.key, required this.data});

  @override
  State<SigninIdpwScreen> createState() => _SigninIdpwScreenState();
}

class _SigninIdpwScreenState extends State<SigninIdpwScreen> {
  final _idController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  void _onNextButtonPressed() {
    if (_formKey.currentState!.validate()) {
      // 입력값 가져오기
      final id = _idController.text;
      final password = _passwordController.text;

      // GuardianData 객체에 저장
      final updatedData = widget.data.copyWith(
        id: id,
        password: password,
      );

      // ------------------------------
      // 콘솔로 확인
      // ------------------------------
      print("===== 가입 데이터 확인 =====");
      print('Name: ${updatedData.name}');
      print('ID: ${updatedData.id}');
      print('Password: ${updatedData.password}');
      print("============================");

      // ------------------------------
      // 다음 화면으로 객체 전달
      // ------------------------------
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SigninSecondAddinfoScreen(data: updatedData),
        ),
      );

      // 임시 알림
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('아이디 비번 저장 완료!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Pallete.mainWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: SizedBox(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Center(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "${widget.data.name}님,\n사용할 아이디와\n비밀번호를\n입력해주세요.",
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 40,
                                fontFamily: 'IBMPlexSansKRRegular',
                              ),
                            ),
                            const SizedBox(height: 40),
                            Padding(
                              padding: EdgeInsets.only(left: screenWidth * 0.11),
                              child: const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "아이디",
                                  style: TextStyle(
                                    color: Pallete.mainBlack,
                                    fontSize: 20,
                                    fontFamily: "IBMPlexSansKRRegular",
                                  ),
                                ),
                              ),
                            ),
                            MembershipInputContainer(
                              height: 60,
                              controller: _idController,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return '아이디는 필수 입력 사항입니다.';
                                }
                                if (value.length < 6 || value.length > 20) {
                                  return '아이디는 6자 이상 20자 이하이어야 합니다.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: EdgeInsets.only(left: screenWidth * 0.11),
                              child: const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "비밀번호",
                                  style: TextStyle(
                                    color: Pallete.mainBlack,
                                    fontSize: 20,
                                    fontFamily: "IBMPlexSansKRRegular",
                                  ),
                                ),
                              ),
                            ),
                            MembershipInputContainer(
                              height: 60,
                              controller: _passwordController,
                              obscureText: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return '비밀번호는 필수 입력 사항입니다.';
                                }
                                if (value.length < 8 ||
                                    !RegExp(r'[A-Z]').hasMatch(value) ||
                                    !RegExp(r'[a-z]').hasMatch(value) ||
                                    !RegExp(r'[0-9]').hasMatch(value) ||
                                    !RegExp(r'[!@#$%^&*(),.?":{}|<>]')
                                        .hasMatch(value)) {
                                  return '비밀번호는 8자 이상이며 대문자, 소문자, 숫자, 특수문자를 포함해야 합니다.';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 20, top: 10),
            child: MembershipNextButton(
              onPressed: _onNextButtonPressed,
            ),
          ),
        ],
      ),
    );
  }
}

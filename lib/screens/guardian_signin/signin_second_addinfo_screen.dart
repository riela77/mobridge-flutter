import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sodam/models/guardian_data.dart';
import 'package:sodam/pallete.dart';
import 'package:sodam/screens/guardian_signin/signin_guardian_addinfo_screen.dart';
import 'package:sodam/widgets/birthday_input_widget.dart';
import 'package:sodam/widgets/membership_input_container.dart';
import 'package:sodam/widgets/membership_next_button.dart';
import 'package:http/http.dart' as http;

class SigninSecondAddinfoScreen extends StatefulWidget {
  final GuardianData data;
  const SigninSecondAddinfoScreen({super.key, required this.data});

  @override
  State<SigninSecondAddinfoScreen> createState() =>
      _SigninSecondAddinfoScreenState();
}

class _SigninSecondAddinfoScreenState extends State<SigninSecondAddinfoScreen> {
  // TextField controllers
  final _yearController = TextEditingController();
  final _monthController = TextEditingController();
  final _dayController = TextEditingController();
  final _phoneController1 = TextEditingController();
  final _phoneController2 = TextEditingController();
  final _phoneController3 = TextEditingController();
  final _emailController = TextEditingController();
  String? _relationship;
  final List<String> _relationshipOptions = [
    '부', '모', '아들', '딸', '친구', '기타'
  ];
  // Form
  final _formKey = GlobalKey<FormState>();

  Future<void> _onNextButtonPressed() async {
    if (_formKey.currentState!.validate()) {
      if (_relationship == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("사용자와의 관계를 선택해주세요.")),
        );
        return;
      }

      final year = _yearController.text;
      final month = _monthController.text;
      final day = _dayController.text;
      final email = _emailController.text;

      final birthday = '$year-${month.padLeft(2, '0')}-${day.padLeft(2, '0')}';
      final phoneNumber =
          '${_phoneController1.text}-${_phoneController2.text}-${_phoneController3.text}';

      final extraGuardianData = widget.data.copyWith(
        birth: birthday,
        phone: phoneNumber,
        email: email,
        relationship: _relationship, // 선택값 추가
      );

      // ------------------------------
      // FastAPI 서버로 DB 전송
      // ------------------------------
      try {
        final uri = Uri.parse('http://서버주소:포트/guardian_signup'); // 서버 주소 & 포트 수정
        final response = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': extraGuardianData.name,
            'id': extraGuardianData.id,
            'password': extraGuardianData.password,
            'birth': extraGuardianData.birth,
            'phone': extraGuardianData.phone,
            'email': extraGuardianData.email,
            'relationship': extraGuardianData.relationship, // 서버 전송
          }),
        );

        if (response.statusCode == 200) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('입력 완료!')),
          );

          await Future.delayed(const Duration(seconds: 1));
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SigninGuardianAddinfoScreen(
                data: extraGuardianData,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('입력 실패: ${response.statusCode}')),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('입력 실패: $e')),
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
                                  text: "먼저,\n ",
                                  style: TextStyle(
                                    fontSize: 40,
                                    fontFamily: "IBMPlexSansKRRegular",
                                    color: Colors.black,
                                  ),
                                ),
                                TextSpan(
                                  text: "보호자",
                                  style: TextStyle(
                                    fontSize: 40,
                                    fontFamily: "IBMPlexSansKRRegular",
                                    color: Pallete.mainBlue, // 다른 색상 적용
                                  ),
                                ),
                                TextSpan(
                                  text: "님의 정보를\n 입력해주세요.",
                                  style: TextStyle(
                                    fontSize: 40,
                                    fontFamily: "IBMPlexSansKRRegular",
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.11, bottom: 10, top: 20),
                            child: const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "사용자와의 관계",
                                style: TextStyle(
                                  color: Pallete.mainBlack,
                                  fontSize: 20,
                                  fontFamily: "IBMPlexSansKRRegular",
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Pallete.sodamGray, width: 1),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.15),
                                    spreadRadius: 2,
                                    blurRadius: 5,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  hint: const Text(
                                    "관계를 선택해주세요",
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  value: _relationship,
                                  isExpanded: true,
                                  icon: const Icon(Icons.keyboard_arrow_down),
                                  iconSize: 24,
                                  onChanged: (String? newValue) {
                                    setState(() {
                                      _relationship = newValue;
                                    });
                                  },
                                  items: _relationshipOptions
                                      .map<DropdownMenuItem<String>>((String value) {
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(
                                        value,
                                        style: const TextStyle(fontSize: 16, color: Colors.black),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ),


                          //생년월일입력
                          Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.11),
                            child: const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "생년월일",
                                style: TextStyle(
                                  color: Pallete.mainBlack,
                                  fontSize: 20,
                                  fontFamily: "IBMPlexSansKRRegular",
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.only(top: 0.0), // 위쪽 여백 제거
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const SizedBox(height: 10),
                                BirthdayInputWidget(
                                    yearController: _yearController,
                                    monthController: _monthController,
                                    dayController: _dayController),
                                const SizedBox(height: 20),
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
                                  padding:
                                      EdgeInsets.only(left: screenWidth * 0.1),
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
                                            FilteringTextInputFormatter
                                                .digitsOnly
                                          ],
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return '번호를 입력해주세요.';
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
                                            FilteringTextInputFormatter
                                                .digitsOnly
                                          ],
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return '번호를 입력해주세요.';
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
                                            FilteringTextInputFormatter
                                                .digitsOnly
                                          ],
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return '번호를 입력해주세요.';
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Padding(
                                  padding: EdgeInsets.only(
                                      left: screenWidth * 0.11, bottom: 10),
                                  child: const Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      "이메일",
                                      style: TextStyle(
                                        color: Pallete.mainBlack,
                                        fontSize: 20,
                                        fontFamily: "IBMPlexSansKRRegular",
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: screenWidth * 0.8,
                                  child: MembershipInputContainer(
                                    height: 42,
                                    controller: _emailController,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return '이메일을 입력해주세요.';
                                      }
                                      if (!RegExp(
                                              r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                                          .hasMatch(value)) {
                                        return '유효한 이메일 주소를 입력해주세요.';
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
              onPressed:
                  _onNextButtonPressed, // destination을 onPressed에서 처리하기 때문에 제거
            ),
          ),
        ],
      ),
    );
  }
}

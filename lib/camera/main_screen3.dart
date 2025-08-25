import 'package:flutter/material.dart';
import 'package:sodam/pallete.dart';
import 'package:sodam/screens/calendar/diary_calendar_screen.dart';
import 'package:sodam/screens/chat/diary_chat_screen2.dart';
import 'package:sodam/screens/chat/memory_chat/memory_chat_screen.dart';
import 'package:sodam/widgets/logout_button_widget.dart';
import 'package:sodam/widgets/main_page_button.dart';

import '../screens/chat/diary_chat_screen.dart';
import '../screens/help_center_screen.dart';
import '../screens/route_view_screen.dart';

class MainScreen3 extends StatefulWidget {
  const MainScreen3({super.key});

  @override
  State<MainScreen3> createState() => _MainScreen3State();
}

class _MainScreen3State extends State<MainScreen3> {
  @override
  Widget build(BuildContext context) {
    // ✅ 이름도 하드코딩
    final String displayName = "승현님";

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 상단 텍스트 영역
                      Column(
                        children: [
                          SizedBox(height: MediaQuery.of(context).size.width * 0.15),
                          const Text(
                            "모비",
                            style: TextStyle(
                              fontSize: 90,
                              color: Color.fromARGB(255, 168, 186, 181),
                              fontFamily: "Gugi",
                              height: 1,
                            ),
                          ),
                          const Text(
                            "섬이랑 육지랑 모두모두 모브릿지",
                            style: TextStyle(
                              fontSize: 21,
                              color: Color.fromARGB(255, 130, 130, 130),
                              fontFamily: "Gugi",
                            ),
                          ),
                          Text(
                            "$displayName, 반가워요",
                            style: const TextStyle(
                              fontSize: 21,
                              color: Color.fromARGB(255, 130, 130, 130),
                              fontFamily: "Gugi",
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // 중앙 버튼 영역
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                MainPageButton(
                                  destination: const DiaryChatScreen(),
                                  text: "예약하기",
                                  backColor: Pallete.mainBlue,
                                  iconPath: "lib/assets/images/chat.png",
                                ),
                                const SizedBox(width: 20),
                                MainPageButton(
                                  destination: const ReservationCalendarScreen(),
                                  text: "예약보기",
                                  backColor: Pallete.sodamButtonGreen,
                                  iconPath: "lib/assets/images/diary.png",
                                ),
                              ],
                            ),
                            const SizedBox(height: 35),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                MainPageButton(
                                  destination: RouteViewScreen(name: displayName), // name 필수
                                  text: "노선보기",
                                  backColor: Pallete.sodamButtonPurple,
                                  iconPath: "lib/assets/images/report.png",
                                ),
                                const SizedBox(width: 20),
                                MainPageButton(
                                  destination: const HelpCenterScreen(),
                                  text: "사용 방법",
                                  backColor: Pallete.sodamButtonPink,
                                  iconPath: "lib/assets/images/memory.png",
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // 하단 로그아웃 버튼 영역
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: LogoutButtonWidget(),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:sodam/screens/chat/diary_chat_screen.dart';
//
// class SplashScreen extends StatefulWidget {
//   const SplashScreen({super.key});
//
//   @override
//   State<SplashScreen> createState() => _SplashScreenState();
// }
//
// class _SplashScreenState extends State<SplashScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _animation;
//
//   @override
//   void initState() {
//     super.initState();
//
//     // AnimationController 생성 (0~1, 2초 동안)
//     _controller =
//         AnimationController(vsync: this, duration: const Duration(seconds: 2));
//
//     // fade-in 애니메이션
//     _animation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
//
//     _controller.forward(); // 애니메이션 시작
//
//     // 3초 뒤 화면 이동
//     Future.delayed(const Duration(seconds: 3), () {
//       if (!mounted) return;
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const DiaryChatScreen()),
//       );
//     });
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white, // 배경색
//       body: Center(
//         child: FadeTransition(
//           opacity: _animation,
//           child: Image.asset(
//             'assets/images/android12splash.png', // 로고 이미지 경로
//             width: 200,
//             height: 200,
//           ),
//         ),
//       ),
//     );
//   }
// }

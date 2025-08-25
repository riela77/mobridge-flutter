// import 'package:flutter/material.dart';
// import 'package:intl/date_symbol_data_local.dart';
// import 'package:provider/provider.dart';
// import 'package:sodam/camera/main_screen3.dart';
// import 'camera/user_list_screen.dart';
// import 'models/login_data.dart';
// import 'screens/chat/websocket_provider.dart';
// import './camera/face_login_screen.dart';
//
// Future main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//
//   await initialization(null);
//   await initializeDateFormatting();
//
//   runApp(const MainApp());
// }
//
// Future initialization(BuildContext? context) async {
//   // Splash screen 3초 대기
//   await Future.delayed(const Duration(seconds: 3));
// }
//
// class MainApp extends StatelessWidget {
//   const MainApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return MultiProvider(
//       providers: [
//         ChangeNotifierProvider(create: (_) => LoginDataProvider()),
//         ChangeNotifierProvider(create: (_) => WebSocketProvider()),
//       ],
//       child: const MaterialApp(
//         debugShowCheckedModeBanner: false,
//         home: MainScreen3(), // 앱 시작 화면: 얼굴 로그인
//       ),
//     );
//   }
// }

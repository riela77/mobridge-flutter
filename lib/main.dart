import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'camera/face_login_screen.dart';
import 'screens/chat/websocket_provider.dart';
import 'package:sodam/models/login_data.dart';


Future initialization(BuildContext? context) async {
  // Splash screen for 3 seconds
  await Future.delayed(const Duration(seconds: 3));
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Flutter 엔진 초기화

  // Splash 화면 유지: 3초 대기
  await Future.delayed(const Duration(seconds: 3));
  await initialization(null);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LoginDataProvider()),
      ],
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const FaceLoginScreen(),
    );
  }
}

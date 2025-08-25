import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'camera/face_login_screen.dart';
import 'screens/chat/websocket_provider.dart';
import 'package:sodam/models/login_data.dart';
import 'package:sodam/screens/guardian_signin/signin_second_addinfo_screen.dart';
import 'package:sodam/models/guardian_data.dart';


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
    final GuardianData dummyData = GuardianData(
      name: "홍길동",
      id: "hong123",
      password: "1234",
      birth: "",        // 아직 입력 안 했으니 빈 값
      phone: "",
      email: "",
      relationship: "",
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SigninSecondAddinfoScreen(data: dummyData),
    );
  }
}

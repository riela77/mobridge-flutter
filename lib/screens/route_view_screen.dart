import 'package:flutter/material.dart';
import 'package:sodam/pallete.dart';

class RouteViewScreen extends StatelessWidget {
  final String name;

  const RouteViewScreen({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "노선 보기",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Pallete.sodamBlueGreen,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 상단 안내 텍스트
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Pallete.sodamBlueGreen.withOpacity(0.1),
            child: Text(
              "$name 님을 위한 노선 안내입니다",
              textAlign: TextAlign.center, // ✅ 여기 적용
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 전체 노선
          Expanded(
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Pallete.sodamBlueGreen.withOpacity(0.15),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                    child: const Text(
                      "전체 배편 노선",
                      textAlign: TextAlign.center, // ✅ 올바른 위치
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16),
                      ),
                      child: Image.asset(
                        "lib/assets/images/sample_route.png",
                        fit: BoxFit.fitWidth, // 가로로 꽉 채우기
                        width: double.infinity,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 맞춤 경로
          Expanded(
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Pallete.mainBlue.withOpacity(0.15),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                    child: const Text(
                      "나의 맞춤 경로",
                      textAlign: TextAlign.center, // ✅ 올바른 위치
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16),
                      ),
                      child: Image.asset(
                        "lib/assets/images/sample_route1.png",
                        fit: BoxFit.fitWidth, // 가로로 꽉 채우기
                        width: double.infinity,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 하단 버튼 (뒤로가기)
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Pallete.mainBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 3,
                ),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                label: const Text(
                  "뒤로가기",
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

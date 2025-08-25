import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

const String baseUrl = 'http://180.80.107.6:3344'; // FastAPI 서버 주소

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  List<dynamic> users = [];
  String statusMessage = '데이터 불러오는 중...';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchUsers(); // 앱 시작 시 바로 데이터 조회
  }

  Future<void> fetchUsers() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/users'))
          .timeout(const Duration(seconds: 5));

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        setState(() {
          users = data['users'] ?? [];
          statusMessage = '사용자 ${users.length}명 불러옴';
          isLoading = false;
        });
      } else {
        setState(() {
          statusMessage = '서버 오류: ${res.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        statusMessage = '데이터 불러오기 실패: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('사용자 리스트'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : users.isEmpty
          ? Center(child: Text(statusMessage))
          : ListView.builder(
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundImage: user['photo_url'] != null
                  ? NetworkImage(user['photo_url'])
                  : null,
              child: user['photo_url'] == null
                  ? Text(user['user_id'].toString())
                  : null,
            ),
            title: Text(user['name']),
            subtitle: Text(user['email'] ?? ''),
          );
        },
      ),
    );
  }
}

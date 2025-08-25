//서버랑 통신하는 부분
//http.MultipartRequest 를 사용해서 사진 파일을 POST 전송.
import 'dart:io';
import 'package:http/http.dart' as http;

const String baseUrl = 'http://180.80.107.6:3344';

class ApiService {
  /// 얼굴 이미지 업로드 (DB 저장)
  static Future<bool> uploadFaceImage(File imageFile, String userId) async {
    try {
      final uri = Uri.parse('$baseUrl/upload_face'); // FastAPI 엔드포인트
      final request = http.MultipartRequest('POST', uri)
        ..fields['user_id'] = userId
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();

      if (response.statusCode == 200) {
        return true; // 업로드 성공
      } else {
        print("❌ 업로드 실패: ${response.statusCode}");
        return false;
      }
    } catch (e) {
      print("❌ 업로드 에러: $e");
      return false;
    }
  }
}

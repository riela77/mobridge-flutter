import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// ------------------------------------------------------------
/// Quick start notes (keep for reference):
/// ------------------------------------------------------------
/// pubspec.yaml
///   dependencies:
///     geolocator: ^12.0.0
///     http: ^1.2.2
///
/// Android (app/src/main/AndroidManifest.xml)
///   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
///   <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
///   <!-- Allow cleartext HTTP to 180.80.107.6 (Android 9+) -->
///   <application
///       android:usesCleartextTraffic="true" ...>
///       <!-- Or use a network_security_config if you want domain-scoped rules -->
///   </application>
///
/// If you see an NDK mismatch while building (geolocator_android):
///   android/app/build.gradle.kts
///     android {
///       ndkVersion = "27.0.12077973"
///     }
///
/// iOS (ios/Runner/Info.plist)
///   <key>NSLocationWhenInUseUsageDescription</key>
///   <string>현재 위치 기반 픽업 좌표를 전송하기 위해 위치 권한이 필요합니다.</string>
/// ------------------------------------------------------------

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Visit Sender (FastAPI)',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: const VisitPage(),
    );
  }
}

class VisitPage extends StatefulWidget {
  const VisitPage({super.key});

  @override
  State<VisitPage> createState() => _VisitPageState();
}

class _VisitPageState extends State<VisitPage> {
  // ⚙️ Configure your test IDs here (must exist in DB due to FK constraints)
  final userIdController = TextEditingController(text: '1');
  final hospitalIdController = TextEditingController(text: '1');
  final routeIdController = TextEditingController(text: '1');

  // 📍 Fixed example destination (given in the prompt)
  static const double kDestLat = 37.481368;
  static const double kDestLng = 126.645556;

  bool _busy = false;
  String? _lastResponse;

  @override
  void dispose() {
    userIdController.dispose();
    hospitalIdController.dispose();
    routeIdController.dispose();
    super.dispose();
  }

  Future<void> _sendVisit() async {
    setState(() => _busy = true);
    try {
      // 1) Ensure location permission & services
      final pos = await _determinePosition();

      // 2) Compose payload
      final req = VisitCreateRequest(
        userId: int.parse(userIdController.text.trim()),
        hospitalId: int.parse(hospitalIdController.text.trim()),
        visitTimeIsoUtc: DateTime.now().toUtc().toIso8601String(),
        pickupLat: pos.latitude,
        pickupLng: pos.longitude,
        dropoffLat: kDestLat,
        dropoffLng: kDestLng,
        routeId: int.parse(routeIdController.text.trim()),
      );

      // 3) POST to FastAPI
      final res = await VisitApi.createVisit(req);

      setState(() => _lastResponse = 'HTTP ${res.statusCode}: ${res.body}');

      if (context.mounted) {
        final ok = res.statusCode >= 200 && res.statusCode < 300;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ok ? '전송 성공!' : '전송 실패: HTTP ${res.statusCode}')),
        );
      }
    } on LocationServiceDisabledException {
      setState(() => _lastResponse = '위치 서비스가 꺼져 있습니다. 켜고 다시 시도해주세요.');
    } on PermissionDeniedException {
      setState(() => _lastResponse = '위치 권한이 거부되었습니다. 설정에서 권한을 허용해주세요.');
    } catch (e) {
      setState(() => _lastResponse = '에러: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Send Visit to FastAPI')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('테스트용 기본값 (DB FK 유효 ID 필요)'),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _numField(label: 'user_id', controller: userIdController)),
              const SizedBox(width: 12),
              Expanded(child: _numField(label: 'hospital_id', controller: hospitalIdController)),
              const SizedBox(width: 12),
              Expanded(child: _numField(label: 'route_id', controller: routeIdController)),
            ]),
            const SizedBox(height: 20),
            Row(
              children: const [
                Icon(Icons.flag, size: 20),
                SizedBox(width: 6),
                Text('목적지 (고정) 37.481368, 126.645556'),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _sendVisit,
                icon: _busy
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.send),
                label: Text(_busy ? '전송 중…' : '현재 위치 + 목적지 전송'),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Response:'),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(
                  child: Text(_lastResponse ?? '아직 없음'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField({required String label, required TextEditingController controller}) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  /// Ensures services + permission, then returns current position.
  Future<Position> _determinePosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceDisabledException();
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw PermissionDeniedException('denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw PermissionDeniedException('deniedForever');
    }

    return Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }
}

class PermissionDeniedException implements Exception {
  final String message;
  PermissionDeniedException(this.message);
  @override
  String toString() => 'PermissionDeniedException($message)';
}

class LocationServiceDisabledException implements Exception {
  @override
  String toString() => 'LocationServiceDisabledException';
}

/// Data model for VisitCreateRequest
class VisitCreateRequest {
  final int userId;
  final int hospitalId;
  final String visitTimeIsoUtc; // ISO 8601 (UTC)
  final double pickupLat;
  final double pickupLng;
  final double dropoffLat;
  final double dropoffLng;
  final int routeId;

  VisitCreateRequest({
    required this.userId,
    required this.hospitalId,
    required this.visitTimeIsoUtc,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropoffLat,
    required this.dropoffLng,
    required this.routeId,
  });

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'hospital_id': hospitalId,
    'visit_time': visitTimeIsoUtc,
    'pickup_lat': pickupLat,
    'pickup_lng': pickupLng,
    'dropoff_lat': dropoffLat,
    'dropoff_lng': dropoffLng,
    'route_id': routeId,
  };
}

class VisitApi {
  static const String _baseUrl = 'http://180.80.107.6:3344';

  static Future<http.Response> createVisit(VisitCreateRequest req) async {
    final uri = Uri.parse('$_baseUrl/visits/add');
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    // Optional: simple guard for coordinate range from the API spec
    void _validateLatLng(double lat, double lng) {
      if (lat < 37.3 || lat > 37.6) {
        debugPrint('Warning: lat $lat out of expected [37.3, 37.6]');
      }
      if (lng < 126.6 || lng > 127.1) {
        debugPrint('Warning: lng $lng out of expected [126.6, 127.1]');
      }
    }

    _validateLatLng(req.pickupLat, req.pickupLng);
    _validateLatLng(req.dropoffLat, req.dropoffLng);

    final body = jsonEncode(req.toJson());
    return http.post(uri, headers: headers, body: body).timeout(
      const Duration(seconds: 15),
      onTimeout: () => http.Response('Timeout', 408),
    );
  }
}

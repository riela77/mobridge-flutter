import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';
import 'package:sodam/camera/main_screen3.dart';
import 'package:image/image.dart' as img;
import '../screens/login_screen.dart';
import 'package:http/http.dart' as http;
import '../widgets/move_to_membership_button.dart';
import '../pallete.dart';
import 'package:lottie/lottie.dart';
import 'dart:typed_data';

Future<void> showCroppedFaceDialog(BuildContext context, Uint8List croppedFace) async {
  final image = Image.memory(croppedFace);

  // 이미지 크기를 먼저 얻기 위해서 Image 위젯을 ImageProvider로 감싸고 사이즈를 계산
  final completer = Completer<Size>();
  image.image.resolve(const ImageConfiguration()).addListener(
    ImageStreamListener((ImageInfo info, bool _) {
      final size = Size(info.image.width.toDouble(), info.image.height.toDouble());
      completer.complete(size);
    }),
  );

  final imgSize = await completer.future;

  // 다이얼로그 크기 = 이미지 크기 (너무 큰 경우 화면에 맞게 줄이기)
  final maxWidth = MediaQuery.of(context).size.width * 0.9;
  final maxHeight = MediaQuery.of(context).size.height * 0.7;

  final width = imgSize.width > maxWidth ? maxWidth : imgSize.width;
  final height = imgSize.height > maxHeight ? maxHeight : imgSize.height;

  showDialog(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor: Pallete.sodamIvory, // 앱 톤과 맞춤
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Pallete.sodamLightPink.withOpacity(0.2),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.memory(
                  croppedFace,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "인식된 얼굴 미리보기",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Pallete.mainBlack,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Pallete.sodamLightPink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text("닫기"),
              ),
            ],
          ),
        ),
      );
    },
  );
}




class FaceLoginScreen extends StatefulWidget {
  const FaceLoginScreen({super.key});

  @override
  State<FaceLoginScreen> createState() => _FaceLoginScreenState();
}

class _FaceLoginScreenState extends State<FaceLoginScreen> {
  CameraController? _cameraController;
  late FaceDetector _faceDetector;
  bool _isProcessing = false;
  Rect? _faceRect;
  late CameraDescription _camera;
  XFile? _capturedImage;

  // 기기 방향 → 각도 매핑
  final Map<DeviceOrientation, int> _orientations = const {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  //카메라 초기화
  @override
  void initState() {
    super.initState();
    _initCamera();

    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableContours: true,
        enableClassification: true,
        performanceMode: FaceDetectorMode.fast,
      ),
    );
  }
  Future<Uint8List?> _cropFace(File file, Rect faceRect) async {
    final bytes = await file.readAsBytes();
    final original = img.decodeImage(bytes);
    if (original == null) return null;

    int x = (faceRect.left - faceRect.width * 0.2).toInt(); // 좌우 여유
    int y = (faceRect.top - faceRect.height * 0.3).toInt(); // 위쪽 여유
    int w = (faceRect.width * 1.4).toInt(); // 폭 넓게
    int h = (faceRect.height * 1.6).toInt(); // 위아래 넉넉하게

    if (x < 0) x = 0;
    if (y < 0) y = 0;
    if (x + w > original.width) w = original.width - x;
    if (y + h > original.height) h = original.height - y;

    final cropped = img.copyCrop(original, x: x, y: y, width: w, height: h);
    return Uint8List.fromList(img.encodePng(cropped));
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    _camera = cameras.first;

    _cameraController = CameraController(
      _camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    await _cameraController!.initialize();

    await _cameraController!.startImageStream((image) async {
      if (_isProcessing) return;
      _isProcessing = true;

      try {
        final inputImage = _inputImageFromCameraImage(image);
        if (inputImage == null) {
          _isProcessing = false;
          return;
        }

        final faces = await _faceDetector.processImage(inputImage);

        if (!mounted) return;
        setState(() {
          _faceRect = faces.isNotEmpty ? faces.first.boundingBox : null;
        });
      } catch (_) {
        // 필요시 로깅
      } finally {
        _isProcessing = false;
      }
    });

    if (mounted) setState(() {});
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    // 회전 계산
    final sensorOrientation = _camera.sensorOrientation;
    InputImageRotation? rotation;

    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else {
      final deviceRotation =
      _orientations[_cameraController!.value.deviceOrientation];
      if (deviceRotation == null) return null;

      var rotationCompensation = deviceRotation;
      if (_camera.lensDirection == CameraLensDirection.front) {
        rotation = InputImageRotationValue.fromRawValue(
            (sensorOrientation + rotationCompensation) % 360);
      } else {
        rotation = InputImageRotationValue.fromRawValue(
            (sensorOrientation - rotationCompensation + 360) % 360);
      }
    }
    if (rotation == null) return null;

    // 포맷 검증 (Android=nv21, iOS=bgra8888)
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
      return null;
    }

    // 위 포맷에서는 plane이 1개여야 함
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow, // iOS에서 사용
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }
  // 보호자 로그인
  void _loginGuardian() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }
  // 사용자 로그인
  Future<void> _loginUser() async {
    try {
      if (_cameraController == null || !_cameraController!.value.isInitialized) {
        print("카메라 초기화 안됨");
        return;
      }

      _capturedImage = await _cameraController!.takePicture();
      if (_capturedImage == null || _faceRect == null) {
        print("얼굴 이미지가 없음");
        return;
      }

      final croppedBytes = await _cropFace(File(_capturedImage!.path), _faceRect!);
      if (croppedBytes == null) return;

      if (mounted) {
        final confirmed = await showDialog<bool>(
          context: context,
          barrierDismissible: false, // 바깥 터치로 닫히지 않게
          builder: (_) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "얼굴 확인",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueAccent,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 크롭된 얼굴 이미지
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(
                      croppedBytes,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  ),


                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text("취소"),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text(
                          "확인",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        );

        if (confirmed == true) {
          // ✅ 로그인 성공 알림
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("로그인 성공 🎉"),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          await Future.delayed(const Duration(seconds: 1));

          // ✅ MainScreen3 이동
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainScreen3()),
          );
        }
      }
    } catch (e) {
      print("오류 발생: $e");
    }
  }

  // // 사용자 로그인
  // Future<void> _loginUser() async {
  //   try {
  //     if (_cameraController == null || !_cameraController!.value.isInitialized) {
  //       print("카메라 초기화 안됨");
  //       return;
  //     }
  //
  //     _capturedImage = await _cameraController!.takePicture();
  //     if (_capturedImage == null || _faceRect == null) {
  //       print("얼굴 이미지가 없음");
  //       return;
  //     }
  //
  //     final croppedBytes = await _cropFace(File(_capturedImage!.path), _faceRect!);
  //     if (croppedBytes == null) return;
  //
  //     // ✅ 크롭 이미지 팝업으로 보여주기
  //     if (mounted) {
  //       final confirmed = await showDialog<bool>(
  //         context: context,
  //         builder: (_) => AlertDialog(
  //           title: const Text("크롭된 얼굴 확인"),
  //           content: Image.memory(croppedBytes), // 크롭 이미지 표시
  //           actions: [
  //             TextButton(
  //               onPressed: () => Navigator.pop(context, false), // 취소
  //               child: const Text("취소"),
  //             ),
  //             TextButton(
  //               onPressed: () => Navigator.pop(context, true), // 확인
  //               child: const Text("확인"),
  //             ),
  //           ],
  //         ),
  //       );
  //
  //       // 사용자가 확인하지 않으면 서버 전송하지 않음
  //       if (confirmed != true) return;
  //     }
  //
  //     final request = http.MultipartRequest(
  //       'POST',
  //       Uri.parse('http://180.80.107.6:3344/login'),
  //     );
  //     request.files.add(
  //       http.MultipartFile.fromBytes('file', croppedBytes, filename: 'face.png'),
  //     );
  //     final response = await request.send();
  //
  //     if (response.statusCode == 200) {
  //       if (!mounted) return;
  //       Navigator.pushReplacement(
  //         context,
  //         MaterialPageRoute(builder: (_) => const MainScreen3()),
  //       );
  //     } else {
  //       print("로그인 실패: ${response.statusCode}");
  //     }
  //   } catch (e) {
  //     print("로그인 중 오류: $e");
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final controller = _cameraController;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        titleTextStyle: const TextStyle(
          fontFamily: "IBMPlexSansKRBold",
          fontSize: 20,         // 원하면 글자 크기도 지정 가능
          fontWeight: FontWeight.bold, // 원하면 굵기 지정
          color: Colors.black,   // 글자색
        ),
        title: const Text('MoBridge'),
      ),
      body: (controller == null || !controller.value.isInitialized)
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
        builder: (context, constraints) {
          final previewSize = Size(
            controller.value.previewSize?.width ?? constraints.maxWidth,
            controller.value.previewSize?.height ?? constraints.maxHeight,
          );
          final scaleX = constraints.maxWidth / previewSize.height;
          final scaleY = constraints.maxHeight / previewSize.width;

          return Stack(
            fit: StackFit.expand,
            children: [
              // 카메라 프리뷰는 가로/세로 비가 뒤집히므로 회전 보정
              Transform.scale(
                scale: controller.value.aspectRatio,
                child: Center(child: CameraPreview(controller)),
              ),

              if (_faceRect != null)
                Positioned(
                  left: _faceRect!.left * scaleX,
                  top: _faceRect!.top * scaleY,
                  width: _faceRect!.width * scaleX,
                  height: _faceRect!.height * scaleY,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.green, width: 3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.center,
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  child: CustomPaint(
                    painter: _MaskPainter(), // 반투명 마스크
                  ),
                ),
              ),

              // ✅ 상단 안내 위젯 추가
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text(
                          "안녕하세요, 모브에요!",
                          style: TextStyle(
                            color: Pallete.mainBlack,
                            fontFamily: "IBMPlexSansKRBold",
                            fontSize: 20,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          "만나서 반가워요 :)",
                          style: TextStyle(
                            color: Pallete.mainBlack,
                            fontFamily: "IBMPlexSansKRBold",
                            fontSize: 20,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          "초록색 얼굴 가이드 라인이 뜨면 아래 초록 버튼을 눌러 로그인 진행",
                          style: TextStyle(
                            color: Pallete.mainBlack,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _loginGuardian,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Pallete.mainBlue,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: const Text(
                                  '보호자',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _loginUser,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Pallete.sodamBlueGreen,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: const Text(
                                  '사용자',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text(
                              "아직 계정이 없으신가요?",
                              style: TextStyle(color: Colors.black, fontSize: 14),
                            ),
                            SizedBox(width: 6),
                            MoveToMembershipButton(),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),


            ],
          );
        },
      ),
    );
  }
}
class _MaskPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 화면 전체 흰색 반투명 배경
    final bgPaint = Paint()..color = Pallete.sodamIvory.withOpacity(0.99);

    // 전체 화면 Path
    final fullPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // 중앙 원 모양
    final radius = size.width / 2.5; // 화면 가로 기준 1/4 크기
    final center = Offset(size.width / 2, size.height / 2);
    final circlePath = Path()..addOval(Rect.fromCircle(center: center, radius: radius));

    // Path에서 원 영역만 뚫기
    final maskPath = Path.combine(PathOperation.difference, fullPath, circlePath);

    // 화면에 반투명 흰색 그리기
    canvas.drawPath(maskPath, bgPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

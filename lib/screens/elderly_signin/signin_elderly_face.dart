import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:sodam/models/elderly_data.dart'; // ElderlyData import
import 'package:sodam/pallete.dart';
import 'package:sodam/camera/face_overlay.dart'; // 얼굴 가이드라인 위젯
import 'package:sodam/screens/elderly_signin/signin_elderly_phone_screen.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';


// 얼굴 영역 crop 후 PNG 변환
Future<Uint8List?> _cropFace(File file, Rect faceRect) async {
  final bytes = await file.readAsBytes();
  final original = img.decodeImage(bytes);
  if (original == null) return null;

  int x = faceRect.left.toInt();
  int y = faceRect.top.toInt();
  int w = faceRect.width.toInt();
  int h = faceRect.height.toInt();

  // 이미지 범위 벗어날 경우 방어
  if (x < 0) x = 0;
  if (y < 0) y = 0;
  if (x + w > original.width) w = original.width - x;
  if (y + h > original.height) h = original.height - y;

  final cropped = img.copyCrop(original, x: x, y: y, width: w, height: h);
  return Uint8List.fromList(img.encodePng(cropped));
}

class SigninElderlyFaceScreen extends StatefulWidget {
  final ElderlyData data; // 전달받은 ElderlyData

  const SigninElderlyFaceScreen({super.key, required this.data});

  @override
  State<SigninElderlyFaceScreen> createState() =>
      _SigninElderlyFaceScreenState();
}

class _SigninElderlyFaceScreenState extends State<SigninElderlyFaceScreen> {
  CameraController? _cameraController;
  late FaceDetector _faceDetector;
  bool _isProcessing = false;
  Rect? _faceRect;
  late CameraDescription _camera;
  XFile? _capturedImage;

  // 화면 초기화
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
//카메라 초기화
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
//이미지 스트림으로 얼굴탐지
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
      } finally {
        _isProcessing = false;
      }
    });

    if (mounted) setState(() {});
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final sensorOrientation = _camera.sensorOrientation;
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;
    if (image.planes.isEmpty) return null;

    return InputImage.fromBytes(
      bytes: image.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: InputImageRotation.rotation0deg,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

//사진 촬영
  Future<void> _takePicture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    if (_faceRect == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("얼굴이 인식되지 않았습니다.")),
      );
      return;
    }

    // 1. 사진 촬영
    final file = await _cameraController!.takePicture();

    setState(() {
      _capturedImage = file;
    });

    debugPrint("사진 촬영됨: ${file.path}");

    try {
      // 2. 얼굴 영역 crop
      final croppedBytes = await _cropFace(File(file.path), _faceRect!);
      if (croppedBytes == null) {
        debugPrint("얼굴 크롭 실패");
        return;
      }

      // 3. 서버 업로드
      final uri = Uri.parse('http://서버주소:포트/upload'); // 서버 URL
      final request = http.MultipartRequest('POST', uri);
      request.files.add(http.MultipartFile.fromBytes(
        'file', // 서버에서 받을 파일 이름
        croppedBytes,
        filename: 'face.png',
        contentType: MediaType('image', 'png'),
      ));

      final response = await request.send();
      request.fields['uuid'] = widget.data.uuid ?? '';
      if (response.statusCode == 200) {
        // 서버 저장 성공
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("사진 저장 성공")),
        );

        // 잠시 기다렸다가 다음 화면으로 이동
        await Future.delayed(const Duration(seconds: 1));

        // 다음 화면으로 이동, ElderlyData에 faceImagePath 추가
        final updatedData = widget.data.copyWith(faceImagePath: file.path);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SigninElderlyPhoneScreen(data: updatedData),
          ),
        );
      } else {
        debugPrint("사진 서버 전송 실패: ${response.statusCode}");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("사진 저장 실패")),
        );
      }
    } catch (e) {
      debugPrint("사진 업로드 중 오류: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("사진 업로드 중 오류 발생")),
      );
    }
  }


  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }
//화면 UI
  @override
  Widget build(BuildContext context) {
    final controller = _cameraController;
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Pallete.mainWhite,
      appBar: AppBar(
        backgroundColor: Pallete.mainWhite,
        elevation: 0,
        title: const Text('얼굴 회원가입',
            style: TextStyle(color: Pallete.mainBlack)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            children: [
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 15),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "얼굴을 자동으로 인지합니다.\n초록색 네모 안에 얼굴이 들어가면 아래 '사진찍기' 버튼을 눌러주세요.",
                    style: TextStyle(
                      color: Pallete.mainBlack,
                      fontFamily: "IBMPlexSansKRRegular",
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              SizedBox(height: screenHeight * 0.03),

              // 카메라 / 사진 미리보기 화면
              SizedBox(
                width: 220,
                height: 220,
                child: _capturedImage != null
                    ? Image.file(File(_capturedImage!.path), fit: BoxFit.cover)
                    : controller == null || !controller.value.isInitialized
                    ? const Center(child: CircularProgressIndicator())
                    : Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(controller),
                    FaceOverlay(
                      faceRect: _faceRect,
                      previewWidth: _cameraController!.value.previewSize!.width,
                      previewHeight: _cameraController!.value.previewSize!.height,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 50),

              // 하단 버튼 2개
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _takePicture,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Pallete.mainBlue,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "사진찍기",
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _takePicture,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _capturedImage != null
                              ? Pallete.mainBlue
                              : Colors.grey.shade400,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "다음",
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

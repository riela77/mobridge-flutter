import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:sodam/models/elderly_data.dart'; // ElderlyData import
import '../pallete.dart';
import './face_overlay.dart'; // 얼굴 가이드라인 위젯
import 'package:sodam/screens/elderly_signin/signin_elderly_phone_screen.dart';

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

  Future<void> _takePicture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized)
      return;

    final file = await _cameraController!.takePicture();

    setState(() {
      _capturedImage = file; // 촬영 사진 저장
    });

    debugPrint("사진 촬영됨: ${file.path}");
  }

  void _goNext() {
    if (_capturedImage != null) {
      // 촬영한 사진 경로를 포함한 ElderlyData 생성
      final updatedData =
      widget.data.copyWith(faceImagePath: _capturedImage!.path);

      // 다음 화면으로 이동
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              SigninElderlyPhoneScreen(data: updatedData),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("사진을 먼저 촬영해주세요.")),
      );
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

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
                        onPressed: _goNext,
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

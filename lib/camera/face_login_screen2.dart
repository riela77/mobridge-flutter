// // import 'dart:io';
// // import 'dart:typed_data';
// // import 'package:flutter/material.dart';
// // import 'package:camera/camera.dart';
// // import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
// import 'package:image/image.dart' as img;
// import 'package:http/http.dart' as http;
// import '../pallete.dart';
// import '../screens/login_screen.dart';
// import '../widgets/move_to_membership_button.dart';
// import './face_overlay.dart';
// import './main_screen3.dart';
// //
// // 얼굴 영역 crop 후 PNG 변환
// Future<Uint8List?> _cropFace(File file, Rect faceRect) async {
//   final bytes = await file.readAsBytes();
//   final original = img.decodeImage(bytes);
//   if (original == null) return null;
//
//   int x = faceRect.left.toInt();
//   int y = faceRect.top.toInt();
//   int w = faceRect.width.toInt();
//   int h = faceRect.height.toInt();
//
//   if (x < 0) x = 0;
//   if (y < 0) y = 0;
//   if (x + w > original.width) w = original.width - x;
//   if (y + h > original.height) h = original.height - y;
//
//   final cropped = img.copyCrop(original, x: x, y: y, width: w, height: h);
//   return Uint8List.fromList(img.encodePng(cropped));
// }
//
// // class FaceLoginScreen extends StatefulWidget {
// //   const FaceLoginScreen({super.key});
// //
// //   @override
// //   State<FaceLoginScreen> createState() => _FaceLoginScreenState();
// // }
// //
// // class _FaceLoginScreenState extends State<FaceLoginScreen> {
// //   CameraController? _cameraController;
// //   late FaceDetector _faceDetector;
// //   bool _isProcessing = false;
// //   XFile? _capturedImage;
// //   Rect? _faceRect;
// //   late CameraDescription _camera;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //     _initCamera();
// //     _faceDetector = FaceDetector(
// //       options: FaceDetectorOptions(
// //         enableContours: false, // 단순 얼굴 인식만 테스트
// //         enableClassification: false,
// //         performanceMode: FaceDetectorMode.fast,
// //       ),
// //     );
// //   }
// //
// //   @override
// //   void dispose() {
// //     _cameraController?.dispose();
// //     _faceDetector.close();
// //     super.dispose();
// //   }
// //
//   // 보호자 로그인
//   void _loginGuardian() {
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const LoginScreen()),
//     );
//   }
//
//   // 사용자 로그인
//   Future<void> _loginUser() async {
//     try {
//       if (_cameraController == null || !_cameraController!.value.isInitialized) {
//         print("카메라 초기화 안됨");
//         return;
//       }
//
//       _capturedImage = await _cameraController!.takePicture();
//       if (_capturedImage == null || _faceRect == null) {
//         print("얼굴 이미지가 없음");
//         return;
//       }
//
//       final croppedBytes = await _cropFace(File(_capturedImage!.path), _faceRect!);
//       if (croppedBytes == null) return;
//
//       final request = http.MultipartRequest(
//         'POST',
//         Uri.parse('http://180.80.107.6:3344/login'),
//       );
//       request.files.add(
//         http.MultipartFile.fromBytes('file', croppedBytes, filename: 'face.png'),
//       );
//       final response = await request.send();
//
//       if (response.statusCode == 200) {
//         if (!mounted) return;
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (_) => const MainScreen3()),
//         );
//       } else {
//         print("로그인 실패: ${response.statusCode}");
//       }
//     } catch (e) {
//       print("로그인 중 오류: $e");
//     }
//   }
//
// //   // 카메라 초기화 및 얼굴 탐지
// //   Future<void> _initCamera() async {
// //     final cameras = await availableCameras();
// //     _camera = cameras.firstWhere((cam) => cam.lensDirection == CameraLensDirection.front);
// //     _cameraController = CameraController(
// //       _camera,
// //       ResolutionPreset.high,
// //       enableAudio: false,
// //       imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
// //     );
// //
// //     await _cameraController!.initialize();
// //
// //     await _cameraController!.startImageStream((image) async {
// //       if (_isProcessing) return;
// //       _isProcessing = true;
// //
// //       try {
// //         final inputImage = InputImage.fromBytes(
// //           bytes: image.planes.first.bytes,
// //           metadata: InputImageMetadata(
// //             size: Size(image.width.toDouble(), image.height.toDouble()),
// //             rotation: InputImageRotation.rotation0deg,
// //             format: InputImageFormatValue.fromRawValue(image.format.raw)!,
// //             bytesPerRow: image.planes.first.bytesPerRow,
// //           ),
// //         );
// //
// //         final faces = await _faceDetector.processImage(inputImage);
// //         if (!mounted) return;
// //
// //         setState(() {
// //           _faceRect = faces.isNotEmpty ? faces.first.boundingBox : null;
// //         });
// //       } catch (_) {} finally {
// //         _isProcessing = false;
// //       }
// //     });
// //
// //     if (mounted) setState(() {});
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final controller = _cameraController;
// //     double screenHeight = MediaQuery.of(context).size.height;
// //     double screenWidth = MediaQuery.of(context).size.width;
// //
// //     return Scaffold(
// //       body: controller == null || !controller.value.isInitialized
// //           ? const Center(child: CircularProgressIndicator())
// //           : Stack(
// //         children: [
// //           // 전체 화면 카메라
// //           CameraPreview(controller),
// //           // 얼굴 가이드라인
// //           FaceOverlay(
// //             faceRect: _faceRect,
// //             scaleX: screenWidth / controller.value.previewSize!.height,
// //             scaleY: screenHeight / controller.value.previewSize!.width,
// //           ),
// //           // UI 겹치기
// //           Positioned(
// //             top: 50,
// //             left: 20,
// //             right: 20,
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 const Text(
// //                   "안녕하세요, 모브에요!",
// //                   style: TextStyle(
// //                     color: Pallete.mainWhite,
// //                     fontFamily: "IBMPlexSansKRBold",
// //                     fontSize: 22,
// //                   ),
// //                 ),
// //                 const SizedBox(height: 8),
// //                 const Text(
// //                   "만나서 반가워요 :)",
// //                   style: TextStyle(
// //                     color: Pallete.mainWhite,
// //                     fontFamily: "IBMPlexSansKRBold",
// //                     fontSize: 22,
// //                   ),
// //                 ),
// //                 const SizedBox(height: 50),
// //                 Row(
// //                   children: [
// //                     Expanded(
// //                       child: ElevatedButton(
// //                         onPressed: _loginGuardian,
// //                         style: ElevatedButton.styleFrom(
// //                           backgroundColor: Pallete.mainBlue,
// //                           shape: RoundedRectangleBorder(
// //                             borderRadius: BorderRadius.circular(15),
// //                           ),
// //                           padding: const EdgeInsets.symmetric(vertical: 16),
// //                         ),
// //                         child: const Text(
// //                           '보호자',
// //                           style: TextStyle(
// //                             fontSize: 18,
// //                             fontWeight: FontWeight.bold,
// //                             color: Colors.white,
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                     const SizedBox(width: 12),
// //                     Expanded(
// //                       child: ElevatedButton(
// //                         onPressed: _loginUser,
// //                         style: ElevatedButton.styleFrom(
// //                           backgroundColor: Pallete.sodamBlueGreen,
// //                           shape: RoundedRectangleBorder(
// //                             borderRadius: BorderRadius.circular(15),
// //                           ),
// //                           padding: const EdgeInsets.symmetric(vertical: 16),
// //                         ),
// //                         child: const Text(
// //                           '사용자',
// //                           style: TextStyle(
// //                             fontSize: 18,
// //                             fontWeight: FontWeight.bold,
// //                             color: Colors.white,
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //                 const SizedBox(height: 20),
// //                 Row(
// //                   mainAxisAlignment: MainAxisAlignment.center,
// //                   children: const [
// //                     Text(
// //                       "아직 계정이 없으신가요?",
// //                       style: TextStyle(color: Colors.white, fontSize: 17),
// //                     ),
// //                     SizedBox(width: 10),
// //                     MoveToMembershipButton(),
// //                   ],
// //                 ),
// //               ],
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

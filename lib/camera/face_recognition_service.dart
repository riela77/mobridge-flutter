import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceRecognitionService {
  static final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: false,
      enableLandmarks: false,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  /// 카메라에서 얼굴이 감지되면 true 반환
  static Future<bool> detectFace(CameraController controller) async {
    // 카메라에서 한 프레임 가져오기
    final XFile file = await controller.takePicture();
    final inputImage = InputImage.fromFilePath(file.path);

    final List<Face> faces = await _faceDetector.processImage(inputImage);

    return faces.isNotEmpty;
  }
}

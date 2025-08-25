import 'package:flutter/material.dart';

class FaceOverlay extends StatelessWidget {
  final Rect? faceRect;
  final double previewWidth;
  final double previewHeight;

  const FaceOverlay({
    super.key,
    required this.faceRect,
    required this.previewWidth,
    required this.previewHeight,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FacePainter(faceRect, previewWidth, previewHeight),
    );
  }
}

class _FacePainter extends CustomPainter {
  final Rect? faceRect;
  final double previewWidth;
  final double previewHeight;


  _FacePainter(this.faceRect, this.previewWidth, this.previewHeight);

  @override
  void paint(Canvas canvas, Size size) {
    if (faceRect == null) return;

    final paint = Paint()
      ..color = Colors.green
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // 화면 크기와 InputImage 크기 비율 계산
    double scaleX = size.width / previewWidth;
    double scaleY = size.height / previewHeight;

    // 전면 카메라 좌우 반전 처리
    Rect scaledRect = Rect.fromLTRB(
      size.width - faceRect!.right * scaleX,
      faceRect!.top * scaleY,
      size.width - faceRect!.left * scaleX,
      faceRect!.bottom * scaleY,
    );

    canvas.drawRect(scaledRect, paint);
  }

  @override
  bool shouldRepaint(covariant _FacePainter oldDelegate) {
    return oldDelegate.faceRect != faceRect;
  }
}

import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Draws real MLKit skeleton landmarks on top of the camera preview.
///
/// Coordinate mapping follows the MLKit flutter example approach:
///   - imageSize: raw camera image dimensions (landscape)
///   - rotation: how much the image is rotated from portrait
///   - isFrontCamera: if true, mirror horizontally
class PoseOverlayPainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final InputImageRotation rotation;
  final bool isFrontCamera;

  const PoseOverlayPainter({
    required this.poses,
    required this.imageSize,
    required this.rotation,
    this.isFrontCamera = true,
  });

  static final _legPaint = Paint()
    ..color = const Color(0xFF23E08A)
    ..strokeWidth = 3.5
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  static final _armPaint = Paint()
    ..color = const Color(0xFF2F7DF6)
    ..strokeWidth = 3.0
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  static final _torsoPaint = Paint()
    ..color = const Color(0xCCFFFFFF)
    ..strokeWidth = 2.5
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  static final _dotPaint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;

  static const _bones = [
    // Torso
    [PoseLandmarkType.leftShoulder,  PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftHip,       PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftShoulder,  PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    // Right arm
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow,    PoseLandmarkType.rightWrist],
    // Left arm
    [PoseLandmarkType.leftShoulder,  PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow,     PoseLandmarkType.leftWrist],
    // Right leg
    [PoseLandmarkType.rightHip,   PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee,  PoseLandmarkType.rightAnkle],
    // Left leg
    [PoseLandmarkType.leftHip,    PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee,   PoseLandmarkType.leftAnkle],
  ];

  static const _legLandmarks = {
    PoseLandmarkType.rightHip,  PoseLandmarkType.leftHip,
    PoseLandmarkType.rightKnee, PoseLandmarkType.leftKnee,
    PoseLandmarkType.rightAnkle, PoseLandmarkType.leftAnkle,
  };

  static const _armLandmarks = {
    PoseLandmarkType.rightShoulder, PoseLandmarkType.leftShoulder,
    PoseLandmarkType.rightElbow,    PoseLandmarkType.leftElbow,
    PoseLandmarkType.rightWrist,    PoseLandmarkType.leftWrist,
  };

  @override
  void paint(Canvas canvas, Size size) {
    for (final pose in poses) {
      _drawBones(canvas, size, pose);
      _drawJoints(canvas, size, pose);
    }
  }

  void _drawBones(Canvas canvas, Size size, Pose pose) {
    for (final bone in _bones) {
      final a = pose.landmarks[bone[0]];
      final b = pose.landmarks[bone[1]];
      if (a == null || b == null) continue;
      if (a.likelihood < 0.5 || b.likelihood < 0.5) continue;

      final paint = _legLandmarks.contains(bone[0])
          ? _legPaint
          : _armLandmarks.contains(bone[0])
              ? _armPaint
              : _torsoPaint;

      canvas.drawLine(_map(a, size), _map(b, size), paint);
    }
  }

  void _drawJoints(Canvas canvas, Size size, Pose pose) {
    const joints = [
      PoseLandmarkType.nose,
      PoseLandmarkType.leftShoulder,  PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftElbow,     PoseLandmarkType.rightElbow,
      PoseLandmarkType.leftWrist,     PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftHip,       PoseLandmarkType.rightHip,
      PoseLandmarkType.leftKnee,      PoseLandmarkType.rightKnee,
      PoseLandmarkType.leftAnkle,     PoseLandmarkType.rightAnkle,
    ];

    for (final type in joints) {
      final l = pose.landmarks[type];
      if (l == null || l.likelihood < 0.5) continue;
      final o = _map(l, size);
      final color = _legLandmarks.contains(type)
          ? const Color(0xFF23E08A)
          : _armLandmarks.contains(type)
              ? const Color(0xFF2F7DF6)
              : Colors.white;
      canvas.drawCircle(o, 5.0, _dotPaint);
      canvas.drawCircle(o, 5.0, Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0);
    }
  }

  Offset _map(PoseLandmark l, Size canvas) =>
      Offset(_tx(l.x, canvas), _ty(l.y, canvas));

  // ─── Coordinate translation ───────────────────────────────────────────────
  // Source: google_mlkit_flutter coordinate_translator.dart (MIT)

  double _tx(double x, Size canvas) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
        return x / imageSize.height * canvas.width;
      case InputImageRotation.rotation270deg:
        final raw = (imageSize.height - x) / imageSize.height * canvas.width;
        return isFrontCamera ? canvas.width - raw : raw;
      default:
        final raw = x / imageSize.width * canvas.width;
        return isFrontCamera ? canvas.width - raw : raw;
    }
  }

  double _ty(double y, Size canvas) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        return y / imageSize.width * canvas.height;
      default:
        return y / imageSize.height * canvas.height;
    }
  }

  @override
  bool shouldRepaint(PoseOverlayPainter old) =>
      old.poses != poses;
}

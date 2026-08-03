import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Singleton wrapper around MLKit PoseDetector.
/// Converts CameraImage frames to InputImage and returns detected poses.
class PoseService {
  static final _detector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );

  static bool _busy = false;

  static Future<List<Pose>> processFrame(
    CameraImage image,
    InputImageRotation rotation,
  ) async {
    if (_busy) return [];
    _busy = true;
    try {
      final inputImage = _toInputImage(image, rotation);
      if (inputImage == null) return [];
      return await _detector.processImage(inputImage);
    } catch (_) {
      return [];
    } finally {
      _busy = false;
    }
  }

  static InputImage? _toInputImage(CameraImage image, InputImageRotation rotation) {
    try {
      if (Platform.isIOS) {
        // iOS delivers BGRA8888 in a single plane
        return InputImage.fromBytes(
          bytes: image.planes.first.bytes,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: rotation,
            format: InputImageFormat.bgra8888,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        );
      } else {
        // Android: YUV_420_888 — concatenate all planes
        final buffer = WriteBuffer();
        for (final plane in image.planes) {
          buffer.putUint8List(plane.bytes);
        }
        return InputImage.fromBytes(
          bytes: buffer.done().buffer.asUint8List(),
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: rotation,
            format: InputImageFormat.nv21,
            bytesPerRow: image.planes[0].bytesPerRow,
          ),
        );
      }
    } catch (_) {
      return null;
    }
  }

  /// Maps a camera's sensorOrientation (degrees) to MLKit's InputImageRotation.
  static InputImageRotation rotationFor(int sensorOrientation) {
    switch (sensorOrientation) {
      case 0:   return InputImageRotation.rotation0deg;
      case 90:  return InputImageRotation.rotation90deg;
      case 180: return InputImageRotation.rotation180deg;
      default:  return InputImageRotation.rotation270deg;
    }
  }

  static Future<void> close() => _detector.close();
}

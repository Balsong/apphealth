import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Counts reps for a given exercise using joint-angle state machine.
///
/// State machine:
///   UP  →  (angle drops below downThreshold)  →  DOWN
///   DOWN →  (angle rises above upThreshold)   →  UP + rep counted
///
/// Form score for each rep is based on how deep the movement was.
class RepCounter {
  final String exercise;

  bool _isDown = false;
  int _repCount = 0;
  double _minAngleDuringRep = 200.0;
  double _lastFormScore = 85.0;

  RepCounter(this.exercise);

  int get repCount => _repCount;
  double get lastFormScore => _lastFormScore;

  /// Process one MLKit pose. Returns true when a rep is completed.
  bool process(Pose pose) {
    final angle = _keyAngle(pose);
    if (angle == null) return false;

    final t = _thresholds;

    if (!_isDown && angle < t.down) {
      _isDown = true;
      _minAngleDuringRep = angle;
    } else if (_isDown) {
      if (angle < _minAngleDuringRep) _minAngleDuringRep = angle;
      if (angle > t.up) {
        _isDown = false;
        _repCount++;
        _lastFormScore = _formScore(_minAngleDuringRep);
        _minAngleDuringRep = 200.0;
        return true;
      }
    }
    return false;
  }

  /// Returns the current key joint angle (for live display), or null if invisible.
  double? currentAngle(Pose pose) => _keyAngle(pose);

  // ─── Exercise definitions ─────────────────────────────────────────────────

  double? _keyAngle(Pose pose) {
    switch (exercise) {
      case 'squats':
      case 'lunges':
        // Hip → Knee → Ankle on the right side
        return _angle3(
          pose.landmarks[PoseLandmarkType.rightHip],
          pose.landmarks[PoseLandmarkType.rightKnee],
          pose.landmarks[PoseLandmarkType.rightAnkle],
        );
      case 'push_ups':
        // Shoulder → Elbow → Wrist on the right side
        return _angle3(
          pose.landmarks[PoseLandmarkType.rightShoulder],
          pose.landmarks[PoseLandmarkType.rightElbow],
          pose.landmarks[PoseLandmarkType.rightWrist],
        );
      case 'burpees':
        // Track torso angle (shoulder → hip → knee) to detect stand
        return _angle3(
          pose.landmarks[PoseLandmarkType.rightShoulder],
          pose.landmarks[PoseLandmarkType.rightHip],
          pose.landmarks[PoseLandmarkType.rightKnee],
        );
      default:
        return null;
    }
  }

  ({double down, double up}) get _thresholds {
    switch (exercise) {
      case 'push_ups':
        return (down: 80.0, up: 155.0);
      case 'burpees':
        return (down: 90.0, up: 160.0);
      default: // squats, lunges
        return (down: 105.0, up: 160.0);
    }
  }

  /// Form score 0–100 based on min angle reached during the rep.
  double _formScore(double minAngle) {
    switch (exercise) {
      case 'push_ups':
        // Perfect = 60°, shallow = 110°  →  score drops linearly
        return ((1.0 - (minAngle - 60.0) / 60.0) * 100.0).clamp(55.0, 100.0);
      default: // squats, lunges, burpees
        // Perfect = 80°, shallow = 130°
        return ((1.0 - (minAngle - 80.0) / 80.0) * 100.0).clamp(55.0, 100.0);
    }
  }

  // ─── Geometry ─────────────────────────────────────────────────────────────

  double? _angle3(PoseLandmark? a, PoseLandmark? b, PoseLandmark? c) {
    if (a == null || b == null || c == null) return null;
    if (a.likelihood < 0.5 || b.likelihood < 0.5 || c.likelihood < 0.5) return null;

    // Angle at joint B between vectors BA and BC
    final radians = math.atan2(c.y - b.y, c.x - b.x) -
                    math.atan2(a.y - b.y, a.x - b.x);
    var deg = (radians * 180.0 / math.pi).abs();
    if (deg > 180.0) deg = 360.0 - deg;
    return deg;
  }
}

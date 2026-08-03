import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../pose/pose_overlay_painter.dart';
import '../../pose/pose_service.dart';
import '../../pose/rep_counter.dart';
import '../../theme/app_theme.dart';
import 'skeleton_painter.dart';

enum _WorkoutState { idle, active, paused, resting }

class LiveWorkoutScreen extends StatefulWidget {
  final String exerciseName;
  const LiveWorkoutScreen({super.key, required this.exerciseName});

  @override
  State<LiveWorkoutScreen> createState() => _LiveWorkoutScreenState();
}

class _LiveWorkoutScreenState extends State<LiveWorkoutScreen> {
  // ─── workout state ─────────────────────────────────────────────────────────
  _WorkoutState _state = _WorkoutState.idle;
  int _reps = 0;
  int _set = 1;
  int _elapsedSec = 0;
  int _restSec = 0;
  double _formScore = 85.0;
  double _totalFormSum = 0;
  int _formSamples = 0;
  Timer? _elapsedTimer;
  Timer? _restTimer;

  static const int _restDurationSec = 60;
  static const int _setsGoal = 3;
  static const int _repsGoal = 12;

  // ─── pose detection ────────────────────────────────────────────────────────
  CameraController? _camera;
  bool _cameraReady = false;
  bool _isFrontCamera = true;
  InputImageRotation _rotation = InputImageRotation.rotation270deg;
  List<Pose> _poses = [];
  Size _frameSize = Size.zero;
  late RepCounter _repCounter;
  double? _currentAngle; // live joint angle for display badge

  // ─── lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _repCounter = RepCounter(widget.exerciseName);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      CameraDescription cam;
      try {
        cam = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front);
        _isFrontCamera = true;
      } catch (_) {
        cam = cameras.first;
        _isFrontCamera = false;
      }

      _rotation = PoseService.rotationFor(cam.sensorOrientation);

      _camera = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isIOS ? ImageFormatGroup.bgra8888 : ImageFormatGroup.yuv420,
      );

      await _camera!.initialize();
      if (!mounted) return;
      setState(() => _cameraReady = true);

      _camera!.startImageStream(_onFrame);
    } catch (e) {
      // Camera unavailable — fallback to skeleton painter
    }
  }

  void _onFrame(CameraImage image) async {
    if (_state != _WorkoutState.active) return;

    _frameSize = Size(image.width.toDouble(), image.height.toDouble());
    final detected = await PoseService.processFrame(image, _rotation);
    if (!mounted || detected.isEmpty) return;

    final pose = detected.first;
    final repDone = _repCounter.process(pose);

    setState(() {
      _poses = detected;
      _currentAngle = _repCounter.currentAngle(pose);

      if (repDone) {
        _reps = _repCounter.repCount;
        _formScore = _repCounter.lastFormScore;
        _totalFormSum += _formScore;
        _formSamples++;
        HapticFeedback.mediumImpact();

        if (_reps >= _repsGoal) {
          _camera?.stopImageStream();
          if (_set < _setsGoal) {
            _startRest();
          } else {
            _finish();
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    _camera?.stopImageStream();
    _camera?.dispose();
    PoseService.close();
    super.dispose();
  }

  // ─── workout flow ──────────────────────────────────────────────────────────

  void _begin() {
    setState(() => _state = _WorkoutState.active);
    _startElapsedTimer();
  }

  void _startElapsedTimer() {
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSec++);
    });
  }

  void _startRest() {
    _elapsedTimer?.cancel();
    setState(() {
      _state = _WorkoutState.resting;
      _restSec = _restDurationSec;
    });
    HapticFeedback.heavyImpact();
    _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _restSec--);
      if (_restSec <= 0) {
        _restTimer?.cancel();
        _nextSet();
      }
    });
  }

  void _nextSet() {
    _repCounter = RepCounter(widget.exerciseName);
    setState(() {
      _set++;
      _reps = 0;
      _state = _WorkoutState.active;
      _poses = [];
      _currentAngle = null;
    });
    HapticFeedback.mediumImpact();
    _startElapsedTimer();
    // Restart image stream (was stopped after previous set completed)
    try {
      _camera?.startImageStream(_onFrame);
    } catch (_) {}
  }

  void _skipRest() {
    _restTimer?.cancel();
    _nextSet();
  }

  void _pause() {
    _elapsedTimer?.cancel();
    setState(() => _state = _WorkoutState.paused);
  }

  void _resume() {
    setState(() => _state = _WorkoutState.active);
    _startElapsedTimer();
  }

  void _finish() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    context.go('/summary', extra: {
      'reps': _reps,
      'kcal': _kcalBurned,
      'duration': _elapsedSec,
      'exercise': widget.exerciseName,
      'form_score': _avgFormScore,
    });
  }

  // ─── computed properties ───────────────────────────────────────────────────

  double get _kcalBurned => _elapsedSec * 5.0 / 60;
  double get _avgFormScore => _formSamples > 0 ? _totalFormSum / _formSamples : _formScore;

  String get _elapsedStr {
    final m = _elapsedSec ~/ 60;
    final s = _elapsedSec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get _restStr => '0:${_restSec.toString().padLeft(2, '0')}';

  String get _angleBadge {
    if (_currentAngle != null) return '${_currentAngle!.toStringAsFixed(0)}°';
    return '—°';
  }

  String get _feedbackText {
    if (_state == _WorkoutState.resting) return 'Rest · next set in $_restStr';
    if (_poses.isEmpty || _currentAngle == null) return 'Stand in front of the camera';
    final down = widget.exerciseName == 'push_ups' ? 80.0 : 105.0;
    if (_currentAngle! > down) return 'Go lower — depth matters';
    if (_currentAngle! < down) return 'Good depth — come back up!';
    return 'Keep going!';
  }

  Color get _feedbackBg {
    if (_state == _WorkoutState.resting) return const Color(0xB32F7DF6);
    if (_poses.isEmpty || _currentAngle == null) return const Color(0xB3888888);
    final down = widget.exerciseName == 'push_ups' ? 80.0 : 105.0;
    return _currentAngle! < down ? const Color(0xB323B26D) : const Color(0xB3F0843C);
  }

  Color get _feedbackDot {
    if (_state == _WorkoutState.resting) return AppColors.primary;
    if (_poses.isEmpty || _currentAngle == null) return Colors.white54;
    final down = widget.exerciseName == 'push_ups' ? 80.0 : 105.0;
    return _currentAngle! < down ? AppColors.greenBright : AppColors.orange;
  }

  String get _displayName {
    const names = {
      'push_ups': 'Push-ups',
      'lunges': 'Lunges',
      'plank': 'Plank',
      'burpees': 'Burpees',
      'arm_raises': 'Arm raises',
    };
    return names[widget.exerciseName] ?? 'Squats';
  }

  // ─── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.liveBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Camera preview (or striped fallback) ─────────────────────────
          if (_cameraReady && _camera != null)
            CameraPreview(_camera!)
          else
            CustomPaint(painter: _StripedBgPainter()),

          // ── Gradient overlay (always on top of camera) ───────────────────
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.18, 0.55, 1],
                colors: [Color(0x88000000), Color(0x00000000), Color(0x00000000), Color(0xCC000000)],
              ),
            ),
          ),

          // ── Real pose skeleton overlay ───────────────────────────────────
          if (_poses.isNotEmpty && _frameSize != Size.zero && _cameraReady)
            CustomPaint(
              painter: PoseOverlayPainter(
                poses: _poses,
                imageSize: _frameSize,
                rotation: _rotation,
                isFrontCamera: _isFrontCamera,
              ),
            )
          else if (!_cameraReady)
            // Fallback animated skeleton when no camera
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 120),
                child: CustomPaint(
                  size: const Size(290, 400),
                  painter: SkeletonPainter(repCount: _reps),
                ),
              ),
            ),

          // ── Rest overlay ─────────────────────────────────────────────────
          if (_state == _WorkoutState.resting)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Rest', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white)),
                    const SizedBox(height: 8),
                    Text(
                      _restStr,
                      style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -2),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Set ${_set + 1} of $_setsGoal coming up',
                      style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.7)),
                    ),
                    const SizedBox(height: 28),
                    GestureDetector(
                      onTap: _skipRest,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Skip rest', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Joint angle badge (green pill, top-right area) ────────────────
          if (_state != _WorkoutState.resting && _currentAngle != null)
            Positioned(
              top: MediaQuery.of(context).size.height * 0.42,
              right: 70,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xEA23E08A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _angleBadge,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF06301D)),
                ),
              ),
            ),

          // ── Top bar ───────────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => context.go('/exercises'),
                    child: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                      Text(
                        'Set $_set of $_setsGoal',
                        style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        // Show live/camera indicator
                        Container(
                          width: 7, height: 7,
                          decoration: BoxDecoration(
                            color: _cameraReady ? const Color(0xFF23E08A) : Colors.white54,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _cameraReady ? 'AI Live' : 'No camera',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Camera note ───────────────────────────────────────────────────
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 62),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7, height: 7,
                      decoration: const BoxDecoration(color: Color(0xFFFF5A4D), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Camera · video never leaves your phone',
                      style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.45)),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Bottom HUD ────────────────────────────────────────────────────
          if (_state != _WorkoutState.resting)
            Positioned(
              left: 14, right: 14, bottom: 30,
              child: Column(
                children: [
                  // Feedback banner
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: _feedbackBg, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Container(width: 9, height: 9, decoration: BoxDecoration(color: _feedbackDot, shape: BoxShape.circle)),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(_feedbackText, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Stats panel
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      decoration: BoxDecoration(
                        color: const Color(0xA814161A),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('REPS', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5), fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  RichText(
                                    text: TextSpan(children: [
                                      TextSpan(text: '$_reps', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.8)),
                                      TextSpan(text: ' / $_repsGoal', style: TextStyle(fontSize: 22, color: Colors.white.withValues(alpha: 0.4))),
                                    ]),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('FORM', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5), fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  RichText(
                                    text: TextSpan(children: [
                                      TextSpan(
                                        text: '${_formScore.toStringAsFixed(0)}',
                                        style: TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w700,
                                          color: _formScore >= 85 ? AppColors.greenBright : AppColors.orange,
                                        ),
                                      ),
                                      TextSpan(
                                        text: '%',
                                        style: TextStyle(
                                          fontSize: 18,
                                          color: _formScore >= 85 ? AppColors.greenBright : AppColors.orange,
                                        ),
                                      ),
                                    ]),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded, size: 14, color: Colors.white.withValues(alpha: 0.7)),
                              const SizedBox(width: 6),
                              Text(_elapsedStr, style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.7))),
                              const SizedBox(width: 18),
                              const Icon(Icons.local_fire_department_rounded, size: 14, color: AppColors.orange),
                              const SizedBox(width: 6),
                              Text('${_kcalBurned.toStringAsFixed(1)} kcal', style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.7))),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // Action buttons
                          if (_state == _WorkoutState.idle)
                            GestureDetector(
                              onTap: _begin,
                              child: Container(
                                height: 52,
                                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(15)),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
                                    SizedBox(width: 8),
                                    Text('Start', style: AppTextStyles.button),
                                  ],
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: _state == _WorkoutState.active ? _pause : _resume,
                                    child: Container(
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        _state == _WorkoutState.active ? 'Pause' : 'Resume',
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: _finish,
                                    child: Container(
                                      height: 52,
                                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                                      alignment: Alignment.center,
                                      child: const Text('Finish', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.dark)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Striped background fallback ─────────────────────────────────────────────

class _StripedBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF14161A),
    );
    final paint = Paint()..color = const Color(0xFF191C22);
    for (double x = -size.height; x < size.width + size.height; x += 44) {
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + 22, 0)
        ..lineTo(x + 22 + size.height, size.height)
        ..lineTo(x + size.height, size.height)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

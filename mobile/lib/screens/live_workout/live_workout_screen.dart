import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';
import 'skeleton_painter.dart';

enum _WorkoutState { idle, active, paused }

class LiveWorkoutScreen extends StatefulWidget {
  final String exerciseName;
  const LiveWorkoutScreen({super.key, required this.exerciseName});

  @override
  State<LiveWorkoutScreen> createState() => _LiveWorkoutScreenState();
}

class _LiveWorkoutScreenState extends State<LiveWorkoutScreen> {
  _WorkoutState _state = _WorkoutState.idle;
  int _reps = 0;
  int _elapsedSec = 0;
  double _formScore = 92;
  Timer? _timer;

  // Simulated angle for demo
  String get _kneeAngle => '${(145 - _reps * 3).clamp(70, 170)}°';

  String get _elapsedStr {
    final m = _elapsedSec ~/ 60;
    final s = _elapsedSec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get _kcalBurned => _elapsedSec * 5.0 / 60; // ~5 kcal/min (MET estimate)

  String get _feedbackText {
    if (_reps == 0) return 'Stand in front of the camera';
    if (_formScore < 80) return 'Go lower — squat depth';
    return 'Great form — keep going!';
  }

  Color get _feedbackBg {
    if (_formScore < 80) return const Color(0xB3F0843C);
    return const Color(0xB323B26D);
  }

  Color get _feedbackDot {
    if (_formScore < 80) return AppColors.orange;
    return AppColors.greenBright;
  }

  void _begin() {
    setState(() => _state = _WorkoutState.active);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSec++;
        // Simulate a rep every 4 seconds
        if (_elapsedSec % 4 == 0 && _reps < 12) {
          _reps++;
          _formScore = 88 + (_reps % 3) * 3.0;
          HapticFeedback.mediumImpact();
        }
      });
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _state = _WorkoutState.paused);
  }

  void _resume() {
    setState(() => _state = _WorkoutState.active);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSec++);
    });
  }

  void _finish() {
    _timer?.cancel();
    context.go('/summary', extra: {
      'reps': _reps,
      'kcal': _kcalBurned,
      'duration': _elapsedSec,
      'exercise': widget.exerciseName,
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _displayName {
    switch (widget.exerciseName) {
      case 'push_ups': return 'Push-ups';
      case 'lunges': return 'Lunges';
      case 'plank': return 'Plank';
      case 'burpees': return 'Burpees';
      case 'arm_raises': return 'Arm raises';
      default: return 'Squats';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.liveBg,
      body: Stack(
        children: [
          // Striped background (camera placeholder)
          Positioned.fill(
            child: CustomPaint(painter: _StripedBgPainter()),
          ),

          // Gradient overlay
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.22, 0.55, 1],
                  colors: [
                    Color(0x73000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0xBF000000),
                  ],
                ),
              ),
            ),
          ),

          // Skeleton overlay
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 120),
              child: CustomPaint(
                size: const Size(290, 400),
                painter: SkeletonPainter(repCount: _reps),
              ),
            ),
          ),

          // Knee angle badge
          Positioned(
            top: MediaQuery.of(context).size.height * 0.42,
            right: 70,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xEA23E08A),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                _kneeAngle,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF06301D)),
              ),
            ),
          ),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => context.go('/exercises'),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                  Text(
                    _displayName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_outline, color: Colors.white, size: 12),
                        SizedBox(width: 5),
                        Text('On-device', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // "Camera · video never leaves your phone" note
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 58),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(color: Color(0xFFFF5A4D), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Camera · video never leaves your phone',
                      style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.45)),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom HUD
          Positioned(
            left: 14,
            right: 14,
            bottom: 30,
            child: Column(
              children: [
                // Feedback banner
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: _feedbackBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(color: _feedbackDot, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _feedbackText,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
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
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('REPS', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: '$_reps',
                                        style: const TextStyle(
                                          fontSize: 40,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: -0.8,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' / 12',
                                        style: TextStyle(fontSize: 22, color: Colors.white.withOpacity(0.4)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('FORM', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: '${_formScore.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.greenBright,
                                        ),
                                      ),
                                      const TextSpan(
                                        text: '%',
                                        style: TextStyle(fontSize: 18, color: AppColors.greenBright),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Icon(Icons.access_time_rounded, size: 14, color: Colors.white.withOpacity(0.7)),
                            const SizedBox(width: 6),
                            Text(_elapsedStr, style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.7))),
                            const SizedBox(width: 18),
                            const Icon(Icons.local_fire_department_rounded, size: 14, color: AppColors.orange),
                            const SizedBox(width: 6),
                            Text(
                              '${_kcalBurned.toStringAsFixed(1)} kcal',
                              style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.7)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        if (_state == _WorkoutState.idle)
                          GestureDetector(
                            onTap: _begin,
                            child: Container(
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(15),
                              ),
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
                                      color: Colors.white.withOpacity(0.16),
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
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'Finish',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.dark),
                                    ),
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

class _StripedBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = const Color(0xFF14161A));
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

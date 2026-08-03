import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';

class ManualWorkoutScreen extends StatefulWidget {
  final String exerciseName;
  const ManualWorkoutScreen({super.key, required this.exerciseName});

  @override
  State<ManualWorkoutScreen> createState() => _ManualWorkoutScreenState();
}

class _ManualWorkoutScreenState extends State<ManualWorkoutScreen>
    with TickerProviderStateMixin {

  static const int _setsGoal = 3;
  static const int _repsGoal = 12;
  static const int _restSec = 60;

  int _reps = 0;
  int _set = 1;
  int _elapsedSec = 0;
  int _restRemaining = 0;
  bool _resting = false;
  bool _done = false;

  Timer? _elapsedTimer;
  Timer? _restTimer;

  late AnimationController _ringController;
  late AnimationController _scaleController;
  late Animation<double> _ringAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
      ..value = 0.0;
    _scaleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 120));
    _ringAnim = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOut),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOut),
    );
    _startElapsedTimer();
  }

  void _startElapsedTimer() {
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_resting && mounted) setState(() => _elapsedSec++);
    });
  }

  void _addRep() {
    if (_resting || _done) return;
    HapticFeedback.lightImpact();
    _scaleController.forward().then((_) => _scaleController.reverse());

    setState(() => _reps++);

    final target = _reps / _repsGoal;
    _ringController.animateTo(target.clamp(0.0, 1.0));

    if (_reps >= _repsGoal) {
      if (_set >= _setsGoal) {
        _finish();
      } else {
        _startRest();
      }
    }
  }

  void _startRest() {
    setState(() {
      _resting = true;
      _restRemaining = _restSec;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => _restRemaining--);
      if (_restRemaining <= 0) {
        t.cancel();
        _nextSet();
      }
    });
  }

  void _nextSet() {
    setState(() {
      _set++;
      _reps = 0;
      _resting = false;
    });
    _ringController.animateTo(0.0);
  }

  void _finish() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    final kcal = (_repsGoal * _setsGoal * 0.3).round().toDouble();
    context.go('/summary', extra: {
      'reps': _repsGoal * _setsGoal,
      'kcal': kcal,
      'duration': _elapsedSec,
      'exercise': widget.exerciseName,
      'form_score': 0.0,
    });
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    _ringController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  String _fmt(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  String get _displayName => widget.exerciseName
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.liveBg,
      body: SafeArea(
        child: _resting ? _buildRest() : _buildActive(),
      ),
    );
  }

  Widget _buildActive() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Top bar
          Row(
            children: [
              GestureDetector(
                onTap: () => context.go('/exercises'),
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                ),
              ),
              const Spacer(),
              Column(
                children: [
                  Text(_displayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                  Text('Set $_set of $_setsGoal · ${_fmt(_elapsedSec)}', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.55))),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E2230),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Text('Manual', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),

          // Ring counter
          AnimatedBuilder(
            animation: _ringAnim,
            builder: (_, __) => CustomPaint(
              size: const Size(240, 240),
              painter: _RingPainter(progress: _ringController.value),
              child: SizedBox(
                width: 240, height: 240,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _scaleAnim,
                    builder: (_, __) => Transform.scale(
                      scale: _scaleAnim.value,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$_reps',
                            style: const TextStyle(
                              fontSize: 80,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                          Text(
                            'of $_repsGoal reps',
                            style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.5)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),

          // Set progress dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_setsGoal, (i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: i < _set - 1 ? 28 : (i == _set - 1 ? 28 : 10),
              height: 6,
              decoration: BoxDecoration(
                color: i < _set - 1
                    ? AppColors.green
                    : (i == _set - 1 ? AppColors.primary : Colors.white.withOpacity(0.2)),
                borderRadius: BorderRadius.circular(3),
              ),
            )),
          ),
          const SizedBox(height: 32),

          // Tap to add rep button
          GestureDetector(
            onTap: _addRep,
            child: Container(
              width: double.infinity,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.cardLg),
                boxShadow: const [BoxShadow(color: AppColors.primaryShadow, blurRadius: 32, offset: Offset(0, 12))],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 28),
                  SizedBox(width: 8),
                  Text('Rep done', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _finish,
            child: Container(
              width: double.infinity,
              height: 46,
              alignment: Alignment.center,
              child: Text('Finish workout', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.5))),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildRest() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.timer_rounded, color: AppColors.green, size: 48),
          const SizedBox(height: 20),
          const Text('Set complete!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text(
            'Rest for $_restRemaining seconds',
            style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.6)),
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: 100, height: 100,
            child: CustomPaint(
              painter: _RestRingPainter(progress: _restRemaining / _restSec),
              child: Center(
                child: Text(
                  '$_restRemaining',
                  style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          GestureDetector(
            onTap: _nextSet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: const Text('Skip rest', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r = size.width / 2 - 16;

    canvas.drawCircle(
      Offset(cx, cy), r,
      Paint()
        ..color = Colors.white.withOpacity(0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -math.pi / 2,
        progress * 2 * math.pi,
        false,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _RestRingPainter extends CustomPainter {
  final double progress;
  const _RestRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r = size.width / 2 - 8;

    canvas.drawCircle(
      Offset(cx, cy), r,
      Paint()
        ..color = Colors.white.withOpacity(0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -math.pi / 2,
      progress * 2 * math.pi,
      false,
      Paint()
        ..color = AppColors.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RestRingPainter old) => old.progress != progress;
}

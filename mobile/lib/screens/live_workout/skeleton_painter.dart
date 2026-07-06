import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Draws a human skeleton overlay matching the design.
/// [repCount] animates the right leg color (green when in motion).
class SkeletonPainter extends CustomPainter {
  final int repCount;
  const SkeletonPainter({this.repCount = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final bluePaint = Paint()
      ..color = AppColors.skeleton
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final greenPaint = Paint()
      ..color = AppColors.greenBright
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    // Joints (proportional to 300x420 original viewBox → scaled to size)
    double sx(double x) => x / 300 * size.width;
    double sy(double y) => y / 420 * size.height;

    // Torso
    canvas.drawLine(Offset(sx(150), sy(80)), Offset(sx(150), sy(112)), bluePaint);
    canvas.drawLine(Offset(sx(118), sy(116)), Offset(sx(182), sy(116)), bluePaint);
    canvas.drawLine(Offset(sx(150), sy(112)), Offset(sx(150), sy(210)), bluePaint);

    // Arms
    canvas.drawLine(Offset(sx(118), sy(116)), Offset(sx(96), sy(168)), bluePaint);
    canvas.drawLine(Offset(sx(96), sy(168)), Offset(sx(106), sy(206)), bluePaint);
    canvas.drawLine(Offset(sx(182), sy(116)), Offset(sx(204), sy(168)), bluePaint);
    canvas.drawLine(Offset(sx(204), sy(168)), Offset(sx(194), sy(206)), bluePaint);

    // Hip
    canvas.drawLine(Offset(sx(126), sy(206)), Offset(sx(174), sy(206)), bluePaint);

    // Left leg (blue)
    canvas.drawLine(Offset(sx(126), sy(206)), Offset(sx(112), sy(286)), bluePaint);
    canvas.drawLine(Offset(sx(112), sy(286)), Offset(sx(120), sy(372)), bluePaint);

    // Right leg (green when active)
    final rightPaint = repCount > 0 ? greenPaint : bluePaint;
    canvas.drawLine(Offset(sx(174), sy(206)), Offset(sx(188), sy(286)), rightPaint);
    canvas.drawLine(Offset(sx(188), sy(286)), Offset(sx(180), sy(372)), rightPaint);

    // Head
    canvas.drawCircle(
      Offset(sx(150), sy(62)),
      sx(17),
      Paint()
        ..color = AppColors.skeleton
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // Joints — white dots
    final dotPositions = [
      Offset(sx(118), sy(116)),
      Offset(sx(182), sy(116)),
      Offset(sx(96), sy(168)),
      Offset(sx(204), sy(168)),
      Offset(sx(106), sy(206)),
      Offset(sx(194), sy(206)),
      Offset(sx(126), sy(206)),
      Offset(sx(174), sy(206)),
      Offset(sx(112), sy(286)),
      Offset(sx(120), sy(372)),
      Offset(sx(180), sy(372)),
    ];

    for (final pos in dotPositions) {
      canvas.drawCircle(pos, 6, Paint()..color = Colors.white);
    }

    // Right knee — green highlighted dot
    if (repCount > 0) {
      canvas.drawCircle(
        Offset(sx(188), sy(286)),
        9,
        Paint()
          ..color = AppColors.greenBright
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawCircle(Offset(sx(188), sy(286)), 5, Paint()..color = AppColors.greenBright);
    } else {
      canvas.drawCircle(Offset(sx(188), sy(286)), 6, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(SkeletonPainter old) => old.repCount != repCount;
}

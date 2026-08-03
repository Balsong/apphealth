import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.backgroundAlt,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(30, 40, 30, 38),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FORMA',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 5.4, color: AppColors.primary),
              ),
              const Expanded(child: Center(child: _PoseIllustration())),
              Text(
                'The AI coach that watches your form',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.64,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your camera detects exercises, counts reps and corrects your technique in real time.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 26),

              // Feature pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FeaturePill(Icons.auto_awesome_rounded, 'AI form check', isDark),
                    const SizedBox(width: 8),
                    _FeaturePill(Icons.restaurant_rounded, 'Calorie tracking', isDark),
                    const SizedBox(width: 8),
                    _FeaturePill(Icons.bar_chart_rounded, 'Progress', isDark),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _PrimaryButton(label: 'Get started', onTap: () => context.go('/onboard')),
              const SizedBox(height: 6),
              _TextButton(label: 'I already have an account', onTap: () => context.go('/login')),
              const SizedBox(height: 14),
              const _PrivacyBadge(),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;
  const _FeaturePill(this.icon, this.label, this.isDark);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _PoseIllustration extends StatelessWidget {
  const _PoseIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 208, height: 208, child: CustomPaint(painter: _PosePainter()));
  }
}

class _PosePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.44;

    canvas.drawCircle(Offset(cx, cy), r, Paint()
      ..color = Colors.black.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -1.5708, 4.712, false,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    final bodyPaint = Paint()..color = AppColors.textPrimary..strokeWidth = 4..strokeCap = StrokeCap.round;
    final armPaint = Paint()..color = AppColors.primary..strokeWidth = 4..strokeCap = StrokeCap.round;

    canvas.drawCircle(Offset(cx, cy - 44), 13, bodyPaint..style = PaintingStyle.stroke);
    canvas.drawLine(Offset(cx, cy - 31), Offset(cx, cy + 16), bodyPaint..style = PaintingStyle.stroke);
    canvas.drawLine(Offset(cx, cy - 14), Offset(cx - 24, cy + 8), armPaint);
    canvas.drawLine(Offset(cx, cy - 14), Offset(cx + 24, cy + 8), armPaint);
    canvas.drawLine(Offset(cx, cy + 16), Offset(cx - 20, cy + 46), bodyPaint);
    canvas.drawLine(Offset(cx, cy + 16), Offset(cx + 20, cy + 46), bodyPaint);

    canvas.drawCircle(Offset(cx - 24, cy + 8), 5, Paint()..color = AppColors.primary);
    canvas.drawCircle(Offset(cx + 24, cy + 8), 5, Paint()..color = AppColors.primary);
    canvas.drawCircle(Offset(cx - 20, cy + 46), 5, Paint()..color = AppColors.textPrimary);
    canvas.drawCircle(Offset(cx + 20, cy + 46), 5, Paint()..color = AppColors.textPrimary);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.button),
          boxShadow: const [BoxShadow(color: AppColors.primaryShadow, blurRadius: 24, offset: Offset(0, 10))],
        ),
        alignment: Alignment.center,
        child: Text(label, style: AppTextStyles.button),
      ),
    );
  }
}

class _TextButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TextButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.primary)),
      ),
    );
  }
}

class _PrivacyBadge extends StatelessWidget {
  const _PrivacyBadge();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 14, color: isDark ? AppColors.darkTextSecondary : AppColors.textTertiary),
        const SizedBox(width: 6),
        Text(
          'Video never leaves your phone',
          style: TextStyle(fontSize: 13, color: isDark ? AppColors.darkTextSecondary : Colors.black.withOpacity(0.45)),
        ),
      ],
    );
  }
}

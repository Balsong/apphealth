import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: bgColor(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.go('/profile'),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: Icon(Icons.chevron_left_rounded, size: 26, color: textPrimary(context)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text('Health', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary(context))),
                ],
              ),
              const SizedBox(height: 24),

              // Heart rate card
              _HeartRateCard(isDark: isDark),
              const SizedBox(height: 14),

              // Steps card
              _StepsCard(isDark: isDark),
              const SizedBox(height: 14),

              // Distance + floors row
              Row(
                children: [
                  Expanded(child: _MetricCard(
                    icon: Icons.directions_walk_rounded,
                    iconColor: const Color(0xFF2F7DF6),
                    label: 'Distance',
                    value: '4.2',
                    unit: 'km',
                    isDark: isDark,
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _MetricCard(
                    icon: Icons.stairs_rounded,
                    iconColor: AppColors.orange,
                    label: 'Floors',
                    value: '8',
                    unit: 'floors',
                    isDark: isDark,
                  )),
                ],
              ),
              const SizedBox(height: 14),

              // Active calories card
              _MetricCardWide(
                icon: Icons.local_fire_department_rounded,
                iconColor: AppColors.orange,
                label: 'Active calories',
                value: '342',
                unit: 'kcal',
                subtitle: 'Goal: 500 kcal',
                progress: 0.68,
                progressColor: AppColors.orange,
                isDark: isDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Heart rate card ──────────────────────────────────────────────────────────

class _HeartRateCard extends StatelessWidget {
  final bool isDark;
  const _HeartRateCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1)),
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.red.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.favorite_rounded, color: AppColors.red, size: 18),
              ),
              const SizedBox(width: 10),
              Text('Heart Rate', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textSecondaryColor(context))),
              const Spacer(),
              Text('Now', style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RichText(
                text: TextSpan(children: [
                  TextSpan(
                    text: '68',
                    style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: textPrimary(context), height: 1),
                  ),
                  TextSpan(
                    text: ' BPM',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: textSecondaryColor(context)),
                  ),
                ]),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Normal', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ECG-style graph
          SizedBox(
            height: 56,
            child: CustomPaint(
              painter: _EcgPainter(isDark: isDark),
              size: const Size(double.infinity, 56),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Min: 58', style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
              Text('Avg: 72', style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
              Text('Max: 96', style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
            ],
          ),
        ],
      ),
    );
  }
}

class _EcgPainter extends CustomPainter {
  final bool isDark;
  const _EcgPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mid = h / 2;

    final paint = Paint()
      ..color = AppColors.red
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.red.withOpacity(0.15), AppColors.red.withOpacity(0)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    // ECG waveform points (normalized 0–1 for x, -1 to 1 for y)
    final points = [
      Offset(0, mid),
      Offset(w * 0.07, mid),
      Offset(w * 0.10, mid - 5),
      Offset(w * 0.13, mid),
      Offset(w * 0.16, mid),
      Offset(w * 0.19, mid - h * 0.4),  // P wave
      Offset(w * 0.21, mid),
      Offset(w * 0.24, mid + h * 0.2),  // Q
      Offset(w * 0.27, mid - h * 0.85), // R peak
      Offset(w * 0.30, mid + h * 0.3),  // S
      Offset(w * 0.33, mid),
      Offset(w * 0.39, mid - h * 0.25), // T wave
      Offset(w * 0.44, mid),
      Offset(w * 0.55, mid),
      Offset(w * 0.58, mid - 5),
      Offset(w * 0.61, mid),
      Offset(w * 0.64, mid),
      Offset(w * 0.67, mid - h * 0.4),
      Offset(w * 0.69, mid),
      Offset(w * 0.72, mid + h * 0.2),
      Offset(w * 0.75, mid - h * 0.85),
      Offset(w * 0.78, mid + h * 0.3),
      Offset(w * 0.81, mid),
      Offset(w * 0.87, mid - h * 0.25),
      Offset(w * 0.92, mid),
      Offset(w, mid),
    ];

    // Fill area under curve
    final fillPath = Path()..moveTo(0, mid);
    for (final p in points) { fillPath.lineTo(p.dx, p.dy); }
    fillPath.lineTo(w, h);
    fillPath.lineTo(0, h);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // Draw line
    final linePath = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) { linePath.lineTo(points[i].dx, points[i].dy); }
    canvas.drawPath(linePath, paint);
  }

  @override
  bool shouldRepaint(_EcgPainter old) => false;
}

// ─── Steps card ───────────────────────────────────────────────────────────────

class _StepsCard extends StatelessWidget {
  final bool isDark;
  const _StepsCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    const steps = 6842;
    const goal = 10000;
    const progress = steps / goal;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1)),
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 90, height: 90,
            child: CustomPaint(
              painter: _CircleProgressPainter(progress: progress, color: AppColors.green),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(progress * 100).round()}%', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.green)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.green.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.directions_walk_rounded, color: AppColors.green, size: 16),
                    ),
                    const SizedBox(width: 8),
                    Text('Steps', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textSecondaryColor(context))),
                  ],
                ),
                const SizedBox(height: 8),
                RichText(
                  text: TextSpan(children: [
                    TextSpan(
                      text: '6,842',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: textPrimary(context), height: 1),
                    ),
                    TextSpan(
                      text: ' / 10k',
                      style: TextStyle(fontSize: 15, color: textSecondaryColor(context)),
                    ),
                  ]),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.black.withOpacity(0.08),
                    valueColor: const AlwaysStoppedAnimation(AppColors.green),
                    minHeight: 6,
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

class _CircleProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _CircleProgressPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r = size.width / 2 - 8;

    canvas.drawCircle(Offset(cx, cy), r, Paint()
      ..color = color.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -math.pi / 2,
      progress * 2 * math.pi,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CircleProgressPainter old) => old.progress != progress;
}

// ─── Small metric card ────────────────────────────────────────────────────────

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;
  final bool isDark;
  const _MetricCard({required this.icon, required this.iconColor, required this.label, required this.value, required this.unit, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: iconColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 12),
          Text(label, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
          const SizedBox(height: 2),
          RichText(
            text: TextSpan(children: [
              TextSpan(text: value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: textPrimary(context))),
              TextSpan(text: ' $unit', style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
            ]),
          ),
        ],
      ),
    );
  }
}

class _MetricCardWide extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;
  final String subtitle;
  final double progress;
  final Color progressColor;
  final bool isDark;
  const _MetricCardWide({required this.icon, required this.iconColor, required this.label, required this.value, required this.unit, required this.subtitle, required this.progress, required this.progressColor, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: iconColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textSecondaryColor(context))),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
                ],
              ),
              const Spacer(),
              RichText(
                text: TextSpan(children: [
                  TextSpan(text: value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: textPrimary(context))),
                  TextSpan(text: ' $unit', style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.black.withOpacity(0.08),
              valueColor: AlwaysStoppedAnimation(progressColor),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

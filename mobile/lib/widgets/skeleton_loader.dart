import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Animated shimmer placeholder for loading states.
class SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final double radius;
  const SkeletonBox({super.key, required this.width, required this.height, this.radius = 8});

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + _ctrl.value * 3, 0),
              end: Alignment(-0.5 + _ctrl.value * 3, 0),
              colors: [
                Colors.black.withOpacity(0.07),
                Colors.black.withOpacity(0.13),
                Colors.black.withOpacity(0.07),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Pre-built skeletons ──────────────────────────────────────────────────────

/// Skeleton matching the HomeScreen calorie card.
class SkeletonCalorieCard extends StatelessWidget {
  const SkeletonCalorieCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 130, height: 13, radius: 6),
          const SizedBox(height: 8),
          const SkeletonBox(width: 180, height: 34, radius: 8),
          const SizedBox(height: 14),
          const SkeletonBox(width: double.infinity, height: 8, radius: 4),
          const SizedBox(height: 14),
          Row(
            children: const [
              Expanded(child: SkeletonBox(width: double.infinity, height: 32, radius: 8)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(width: double.infinity, height: 32, radius: 8)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(width: double.infinity, height: 32, radius: 8)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton matching a food diary row.
class SkeletonFoodRow extends StatelessWidget {
  const SkeletonFoodRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: const [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 14, radius: 6),
                SizedBox(height: 6),
                SkeletonBox(width: 60, height: 12, radius: 5),
              ],
            ),
          ),
          SkeletonBox(width: 40, height: 14, radius: 6),
        ],
      ),
    );
  }
}

/// Skeleton matching a workout card in the history screen.
class SkeletonWorkoutCard extends StatelessWidget {
  const SkeletonWorkoutCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Row(
        children: const [
          SkeletonBox(width: 42, height: 42, radius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 14, radius: 6),
                SizedBox(height: 6),
                SkeletonBox(width: 80, height: 12, radius: 5),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

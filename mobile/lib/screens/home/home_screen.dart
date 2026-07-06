import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/food_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/workouts_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/skeleton_loader.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _todayLabel() {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    return '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  int _calcStreak(List<dynamic> workouts) {
    if (workouts.isEmpty) return 0;
    final days = workouts
        .map((w) {
          final raw = (w as Map<String, dynamic>)['date'] as String?;
          if (raw == null) return null;
          return DateTime.tryParse(raw);
        })
        .whereType<DateTime>()
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    int streak = 0;
    DateTime cursor = DateTime.now();
    cursor = DateTime(cursor.year, cursor.month, cursor.day);
    for (final day in days) {
      if (day.isAtSameMomentAs(cursor) || day.isAtSameMomentAs(cursor.subtract(const Duration(days: 1)))) {
        streak++;
        cursor = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    final eatenCal = ref.watch(caloriesEatenProvider);
    final burnedCal = ref.watch(caloriesBurnedTodayProvider);
    final workouts = ref.watch(workoutsProvider);

    final String userName = user.maybeWhen(
      data: (u) {
        final name = u['name'] as String?;
        if (name != null && name.isNotEmpty) return name.split(' ').first;
        final email = u['email'] as String? ?? '';
        return email.isNotEmpty ? email.split('@').first : 'there';
      },
      orElse: () => 'there',
    );
    final int goal = user.maybeWhen(
      data: (u) => (u['daily_calorie_target'] as num?)?.toInt() ?? 1900,
      orElse: () => 1900,
    );
    final int remaining = goal - eatenCal + burnedCal;
    final double progress = (eatenCal / goal).clamp(0.0, 1.0);
    final int streak = workouts.maybeWhen(data: _calcStreak, orElse: () => 0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_todayLabel(), style: TextStyle(fontSize: 14, color: Colors.black.withOpacity(0.55))),
                      const SizedBox(height: 2),
                      Text(
                        '${_greeting()}, $userName',
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => context.go('/profile'),
                    child: Container(
                      width: 44, height: 44,
                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'A',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Calorie card — skeleton while user data loads
              if (user.isLoading) const SkeletonCalorieCard()
              else _CalorieCard(
                remaining: remaining,
                goal: goal,
                eaten: eatenCal,
                burned: burnedCal,
                streak: streak,
                progress: progress,
              ),
              const SizedBox(height: 14),


              // Start workout CTA
              GestureDetector(
                onTap: () => context.go('/exercises'),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.dark,
                    borderRadius: BorderRadius.circular(AppRadius.cardLg),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 30, offset: const Offset(0, 14))],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52, height: 52,
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(15)),
                        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Start a workout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                            SizedBox(height: 3),
                            Text('6 exercises · AI form check', style: TextStyle(fontSize: 14, color: Color(0x8CFFFFFF))),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Color(0x7FFFFFFF), size: 22),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Today's plan
              Text(
                "TODAY'S PLAN",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black.withOpacity(0.55), letterSpacing: 0.4),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ExerciseCard(
                      name: 'Squats',
                      detail: '3×12 · ~90 kcal',
                      iconColor: AppColors.primary,
                      iconBg: const Color(0x1A2F7DF6),
                      icon: Icons.person_rounded,
                      onTap: () => context.go('/live?exercise=squats'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ExerciseCard(
                      name: 'Push-ups',
                      detail: '3×10 · ~70 kcal',
                      iconColor: AppColors.orange,
                      iconBg: const Color(0x1AF0843C),
                      icon: Icons.fitness_center_rounded,
                      onTap: () => context.go('/live?exercise=push_ups'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalorieCard extends StatelessWidget {
  final int remaining;
  final int goal;
  final int eaten;
  final int burned;
  final int streak;
  final double progress;
  const _CalorieCard({
    required this.remaining,
    required this.goal,
    required this.eaten,
    required this.burned,
    required this.streak,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1)),
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 28, offset: const Offset(0, 12)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('REMAINING TODAY', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black.withOpacity(0.55))),
                  const SizedBox(height: 2),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: _fmt(remaining),
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.68, color: AppColors.textPrimary),
                        ),
                        const TextSpan(
                          text: ' kcal',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Text('Goal $goal', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.black.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _Stat(label: 'Eaten', value: '$eaten')),
              Container(width: 1, height: 28, color: Colors.black.withOpacity(0.1)),
              Expanded(child: _Stat(label: 'Burned', value: '$burned', valueColor: AppColors.orange)),
              Container(width: 1, height: 28, color: Colors.black.withOpacity(0.1)),
              Expanded(child: _Stat(label: 'Streak', value: streak > 0 ? '$streak days' : '—')),
            ],
          ),
        ],
      ),
    );
  }

  String _fmt(int v) {
    if (v >= 1000) return '${(v ~/ 1000)} ${(v % 1000).toString().padLeft(3, '0')}';
    return '$v';
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Stat({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: Colors.black.withOpacity(0.5))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: valueColor ?? AppColors.textPrimary)),
      ],
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final String name;
  final String detail;
  final Color iconColor;
  final Color iconBg;
  final IconData icon;
  final VoidCallback onTap;
  const _ExerciseCard({required this.name, required this.detail, required this.iconColor, required this.iconBg, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 10),
            Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(detail, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

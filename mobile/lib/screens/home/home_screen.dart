import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/food_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';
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
    final water = ref.watch(waterProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
    final int glasses = water.valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: bgColor(context),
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
                      Text(
                        _todayLabel(),
                        style: TextStyle(fontSize: 14, color: textSecondaryColor(context)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_greeting()}, $userName',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56, color: textPrimary(context)),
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

              // Calorie card
              if (user.isLoading) const SkeletonCalorieCard()
              else _CalorieCard(
                remaining: remaining,
                goal: goal,
                eaten: eatenCal,
                burned: burnedCal,
                streak: streak,
                progress: progress,
                isDark: isDark,
              ),
              const SizedBox(height: 14),

              // Water tracking
              _WaterCard(
                glasses: glasses,
                isDark: isDark,
                onIncrement: () => ref.read(waterProvider.notifier).increment(),
                onDecrement: () => ref.read(waterProvider.notifier).decrement(),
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

              // Today's completed workouts
              if (workouts.hasValue) ...[
                () {
                  final today = DateTime.now();
                  final todayWorkouts = workouts.valueOrNull?.where((w) {
                    final raw = (w as Map)['date'] as String?;
                    final d = raw != null ? DateTime.tryParse(raw) : null;
                    return d != null && d.year == today.year && d.month == today.month && d.day == today.day;
                  }).toList() ?? [];
                  if (todayWorkouts.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("COMPLETED TODAY", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textSecondaryColor(context), letterSpacing: 0.4)),
                      const SizedBox(height: 8),
                      ...todayWorkouts.map((w) {
                        final sets = ((w as Map)['sets'] as List? ?? []);
                        final kcal = (w['calories_burned'] as num?)?.toInt() ?? 0;
                        final exercise = sets.isNotEmpty ? ((sets.first as Map)['exercise_name'] as String? ?? 'Workout') : 'Workout';
                        final name = exercise.replaceAll('_', ' ').split(' ').map((s) => s.isEmpty ? '' : '${s[0].toUpperCase()}${s.substring(1)}').join(' ');
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(color: AppColors.green.withOpacity(0.25)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 20),
                              const SizedBox(width: 10),
                              Expanded(child: Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.green))),
                              Text('$kcal kcal', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 6),
                    ],
                  );
                }(),
              ],

              // Health quick-access
              GestureDetector(
                onTap: () => context.go('/health'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: AppColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.favorite_rounded, color: AppColors.red, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Health', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary(context))),
                            Text('68 BPM · 6,842 steps', style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, size: 20, color: textSecondaryColor(context)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Today's plan
              Text(
                "TODAY'S PLAN",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textSecondaryColor(context), letterSpacing: 0.4),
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
                      isDark: isDark,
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
                      isDark: isDark,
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

class _WaterCard extends StatelessWidget {
  final int glasses;
  final bool isDark;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _WaterCard({
    required this.glasses,
    required this.isDark,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    const goal = 8;
    final pct = (glasses / goal).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(color: const Color(0x1A2F7DF6), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.water_drop_rounded, color: Color(0xFF4FC3F7), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Water · $glasses/$goal glasses',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary(context)),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: Colors.black.withOpacity(0.1),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF4FC3F7)),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Row(
            children: [
              GestureDetector(
                onTap: onDecrement,
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.remove_rounded, size: 16, color: textPrimary(context)),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onIncrement,
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0x1A4FC3F7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add_rounded, size: 16, color: Color(0xFF4FC3F7)),
                ),
              ),
            ],
          ),
        ],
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
  final bool isDark;
  const _CalorieCard({
    required this.remaining,
    required this.goal,
    required this.eaten,
    required this.burned,
    required this.streak,
    required this.progress,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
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
                  Text('REMAINING TODAY', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textSecondaryColor(context))),
                  const SizedBox(height: 2),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: _fmt(remaining),
                          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.68, color: textPrimary(context)),
                        ),
                        TextSpan(
                          text: ' kcal',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: textSecondaryColor(context)),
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
              Expanded(child: _Stat(label: 'Eaten', value: '$eaten', context: context)),
              Container(width: 1, height: 28, color: Colors.black.withOpacity(0.1)),
              Expanded(child: _Stat(label: 'Burned', value: '$burned', valueColor: AppColors.orange, context: context)),
              Container(width: 1, height: 28, color: Colors.black.withOpacity(0.1)),
              Expanded(child: _Stat(label: 'Streak', value: streak > 0 ? '$streak days' : '—', context: context)),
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
  final BuildContext context;
  const _Stat({required this.label, required this.value, this.valueColor, required this.context});

  @override
  Widget build(BuildContext _) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: valueColor ?? textPrimary(context))),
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
  final bool isDark;
  final VoidCallback onTap;
  const _ExerciseCard({required this.name, required this.detail, required this.iconColor, required this.iconBg, required this.icon, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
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
            Text(name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary(context))),
            const SizedBox(height: 2),
            Text(detail, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
          ],
        ),
      ),
    );
  }
}

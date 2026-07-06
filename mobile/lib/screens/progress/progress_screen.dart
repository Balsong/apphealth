import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/workouts_provider.dart';
import '../../theme/app_theme.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workouts = ref.watch(workoutsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: workouts.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.red))),
          data: (list) => _ProgressBody(workouts: list),
        ),
      ),
    );
  }
}

class _ProgressBody extends StatelessWidget {
  final List<dynamic> workouts;
  const _ProgressBody({required this.workouts});

  int get _totalWorkouts => workouts.length;

  int _calcStreak() {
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

  // kcal burned per weekday (Mon=0..Sun=6) for the last 7 days
  List<double> _weeklyKcal() {
    final result = List.filled(7, 0.0);
    final now = DateTime.now();
    for (final w in workouts) {
      final raw = (w as Map<String, dynamic>)['date'] as String?;
      if (raw == null) continue;
      final d = DateTime.tryParse(raw);
      if (d == null) continue;
      final diff = now.difference(d).inDays;
      if (diff < 0 || diff >= 7) continue;
      // weekday 1=Mon..7=Sun → index 0..6
      final idx = d.weekday - 1;
      result[idx] += ((w)['calories_burned'] as num? ?? 0).toDouble();
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final streak = _calcStreak();
    final weeklyKcal = _weeklyKcal();
    final todayIdx = DateTime.now().weekday - 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Progress', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56)),
          const SizedBox(height: 18),

          // Streak + workouts
          Row(
            children: [
              Expanded(child: _StatTile(icon: Icons.local_fire_department_rounded, iconColor: AppColors.orange, label: 'Day streak', value: '$streak')),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(icon: Icons.fitness_center_rounded, iconColor: AppColors.primary, label: 'This month', value: '$_totalWorkouts')),
            ],
          ),
          const SizedBox(height: 18),

          // Weekly activity
          _ChartCard(
            title: 'Weekly activity',
            subtitle: 'Calories burned',
            child: SizedBox(
              height: 140,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(days[v.toInt()], style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(7, (i) => BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: weeklyKcal[i],
                        color: i == todayIdx ? AppColors.primary : AppColors.primary.withOpacity(0.28),
                        width: 20,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  )),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // History link
          GestureDetector(
            onTap: () => context.push('/history'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
              ),
              child: Row(
                children: const [
                  Icon(Icons.history_rounded, color: AppColors.primary, size: 22),
                  SizedBox(width: 12),
                  Text('Workout history', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                  Spacer(),
                  Icon(Icons.chevron_right_rounded, size: 20, color: Color(0x4D3C3C43)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Achievements
          const Text('Achievements', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _AchievementBadge(icon: Icons.local_fire_department_rounded, color: AppColors.orange, label: '7-day streak', unlocked: streak >= 7)),
              const SizedBox(width: 10),
              Expanded(child: _AchievementBadge(icon: Icons.emoji_events_rounded, color: AppColors.primary, label: '90% form', unlocked: _totalWorkouts > 0)),
              const SizedBox(width: 10),
              Expanded(child: _AchievementBadge(icon: Icons.bolt_rounded, color: AppColors.green, label: '1 000 kcal', unlocked: weeklyKcal.fold(0.0, (a, b) => a + b) >= 1000)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  const _StatTile({required this.icon, required this.iconColor, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: iconColor.withOpacity(0.12)),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
              Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const _ChartCard({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1)),
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 28, offset: const Offset(0, 12)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _AchievementBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool unlocked;
  const _AchievementBadge({required this.icon, required this.color, required this.label, required this.unlocked});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: unlocked ? color.withOpacity(0.14) : Colors.black.withOpacity(0.07),
            ),
            child: Icon(icon, color: unlocked ? color : Colors.black.withOpacity(0.25), size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: unlocked ? AppColors.textPrimary : AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (!unlocked) ...[
            const SizedBox(height: 4),
            const Text('Locked', style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
          ],
        ],
      ),
    );
  }
}

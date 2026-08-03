import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/prs_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/workouts_provider.dart';
import '../../theme/app_theme.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workouts = ref.watch(workoutsProvider);
    final user = ref.watch(userProvider);
    final prs = ref.watch(prsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: bgColor(context),
      body: SafeArea(
        child: workouts.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.red))),
          data: (list) => _ProgressBody(
            workouts: list,
            user: user.valueOrNull ?? {},
            prs: prs.valueOrNull ?? [],
            isDark: isDark,
          ),
        ),
      ),
    );
  }
}

class _ProgressBody extends ConsumerWidget {
  final List<dynamic> workouts;
  final Map<String, dynamic> user;
  final List<dynamic> prs;
  final bool isDark;
  const _ProgressBody({required this.workouts, required this.user, required this.prs, required this.isDark});

  int get _totalWorkouts => workouts.length;

  int get _totalKcalBurned => workouts.fold<int>(0, (s, w) => s + ((w as Map)['calories_burned'] as num? ?? 0).toInt());

  int _calcStreak() {
    if (workouts.isEmpty) return 0;
    final days = workouts
        .map((w) => DateTime.tryParse((w as Map)['date'] as String? ?? ''))
        .whereType<DateTime>()
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    int streak = 0;
    DateTime cursor = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    for (final day in days) {
      if (day == cursor || day == cursor.subtract(const Duration(days: 1))) {
        streak++;
        cursor = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  // kcal burned per day for last 7 days (index 0 = 6 days ago, 6 = today)
  List<double> _last7DaysKcal() {
    final result = List.filled(7, 0.0);
    final now = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    for (final w in workouts) {
      final raw = (w as Map)['date'] as String?;
      if (raw == null) continue;
      final d = DateTime.tryParse(raw);
      if (d == null) continue;
      final day = DateTime(d.year, d.month, d.day);
      final diff = now.difference(day).inDays;
      if (diff < 0 || diff >= 7) continue;
      result[6 - diff] += ((w)['calories_burned'] as num? ?? 0).toDouble();
    }
    return result;
  }

  // reps per day for last 7 days
  List<double> _last7DaysReps() {
    final result = List.filled(7, 0.0);
    final now = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    for (final w in workouts) {
      final raw = (w as Map)['date'] as String?;
      if (raw == null) continue;
      final d = DateTime.tryParse(raw);
      if (d == null) continue;
      final day = DateTime(d.year, d.month, d.day);
      final diff = now.difference(day).inDays;
      if (diff < 0 || diff >= 7) continue;
      final sets = ((w)['sets'] as List? ?? []);
      for (final s in sets) {
        result[6 - diff] += ((s as Map)['reps'] as num? ?? 0).toDouble();
      }
    }
    return result;
  }

  double? _bmi() {
    final w = (user['weight_kg'] as num?)?.toDouble();
    final h = (user['height_cm'] as num?)?.toDouble();
    if (w == null || h == null || h <= 0) return null;
    return w / ((h / 100) * (h / 100));
  }

  String _bmiLabel(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  Color _bmiColor(double bmi) {
    if (bmi < 18.5) return AppColors.orange;
    if (bmi < 25) return AppColors.green;
    if (bmi < 30) return AppColors.orange;
    return AppColors.red;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = _calcStreak();
    final kcalData = _last7DaysKcal();
    final repsData = _last7DaysReps();
    final bmi = _bmi();
    final totalWeekKcal = kcalData.fold(0.0, (a, b) => a + b);

    // Day labels: Mon, Tue, etc for last 7 days
    final now = DateTime.now();
    final dayLabels = List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      const short = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      return short[d.weekday - 1];
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Progress', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56, color: textPrimary(context))),
          const SizedBox(height: 18),

          // Top stats row
          Row(
            children: [
              Expanded(child: _StatTile(
                icon: Icons.local_fire_department_rounded,
                iconColor: AppColors.orange,
                label: 'Day streak',
                value: '$streak',
                isDark: isDark,
                context: context,
              )),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(
                icon: Icons.fitness_center_rounded,
                iconColor: AppColors.primary,
                label: 'Workouts',
                value: '$_totalWorkouts',
                isDark: isDark,
                context: context,
              )),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _StatTile(
                icon: Icons.bolt_rounded,
                iconColor: AppColors.green,
                label: 'kcal burned',
                value: '$_totalKcalBurned',
                isDark: isDark,
                context: context,
              )),
              const SizedBox(width: 12),
              if (bmi != null)
                Expanded(child: _StatTile(
                  icon: Icons.monitor_weight_outlined,
                  iconColor: _bmiColor(bmi),
                  label: 'BMI · ${_bmiLabel(bmi)}',
                  value: bmi.toStringAsFixed(1),
                  isDark: isDark,
                  context: context,
                ))
              else
                const Expanded(child: SizedBox()),
            ],
          ),
          const SizedBox(height: 18),

          // 7-day calorie burn chart
          _ChartCard(
            title: 'Calories burned',
            subtitle: 'Last 7 days · ${totalWeekKcal.toInt()} kcal',
            isDark: isDark,
            context: context,
            child: SizedBox(
              height: 140,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(dayLabels[v.toInt()], style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
                        ),
                      ),
                    ),
                  ),
                  barGroups: List.generate(7, (i) => BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: kcalData[i],
                        color: i == 6 ? AppColors.orange : AppColors.orange.withOpacity(0.3),
                        width: 20,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  )),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 7-day reps chart
          if (repsData.any((v) => v > 0)) ...[
            _ChartCard(
              title: 'Reps',
              subtitle: 'Last 7 days · ${repsData.fold(0.0, (a, b) => a + b).toInt()} total',
              isDark: isDark,
              context: context,
              child: SizedBox(
                height: 120,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) => Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(dayLabels[v.toInt()], style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
                          ),
                        ),
                      ),
                    ),
                    barGroups: List.generate(7, (i) => BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: repsData[i],
                          color: i == 6 ? AppColors.primary : AppColors.primary.withOpacity(0.3),
                          width: 20,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    )),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Personal records
          if (prs.isNotEmpty) ...[
            Text('Personal records', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimary(context))),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
              ),
              child: Column(
                children: List.generate(prs.length, (i) {
                  final pr = prs[i] as Map<String, dynamic>;
                  final name = (pr['exercise_name'] as String? ?? '').replaceAll('_', ' ');
                  final maxReps = (pr['max_reps'] as num?)?.toInt() ?? 0;
                  final bestForm = (pr['best_form'] as num?)?.toDouble() ?? 0;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      border: i < prs.length - 1 ? const Border(bottom: BorderSide(color: Color(0x113C3C43))) : null,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0x1AFFD700),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFE5A800), size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${name[0].toUpperCase()}${name.substring(1)}',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: textPrimary(context)),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('$maxReps reps', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: textPrimary(context))),
                            if (bestForm > 0)
                              Text('${bestForm.toStringAsFixed(0)}% form', style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // History link
          GestureDetector(
            onTap: () => context.push('/history'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
              ),
              child: Row(
                children: [
                  const Icon(Icons.history_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(width: 12),
                  Text('Full workout history', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: textPrimary(context))),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded, size: 20, color: textSecondaryColor(context)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Achievements
          Text('Achievements', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimary(context))),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _AchievementBadge(
                icon: Icons.local_fire_department_rounded,
                color: AppColors.orange,
                label: '7-day streak',
                unlocked: streak >= 7,
                isDark: isDark,
                context: context,
              )),
              const SizedBox(width: 10),
              Expanded(child: _AchievementBadge(
                icon: Icons.emoji_events_rounded,
                color: const Color(0xFFE5A800),
                label: 'First PR',
                unlocked: prs.isNotEmpty,
                isDark: isDark,
                context: context,
              )),
              const SizedBox(width: 10),
              Expanded(child: _AchievementBadge(
                icon: Icons.bolt_rounded,
                color: AppColors.green,
                label: '500 kcal week',
                unlocked: totalWeekKcal >= 500,
                isDark: isDark,
                context: context,
              )),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _AchievementBadge(
                icon: Icons.fitness_center_rounded,
                color: AppColors.primary,
                label: '10 workouts',
                unlocked: _totalWorkouts >= 10,
                isDark: isDark,
                context: context,
              )),
              const SizedBox(width: 10),
              Expanded(child: _AchievementBadge(
                icon: Icons.star_rounded,
                color: AppColors.orange,
                label: '90% form',
                unlocked: prs.any((p) => ((p as Map)['best_form'] as num? ?? 0) >= 90),
                isDark: isDark,
                context: context,
              )),
              const SizedBox(width: 10),
              Expanded(child: _AchievementBadge(
                icon: Icons.calendar_month_rounded,
                color: AppColors.primary,
                label: '30 workouts',
                unlocked: _totalWorkouts >= 30,
                isDark: isDark,
                context: context,
              )),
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
  final bool isDark;
  final BuildContext context;
  const _StatTile({required this.icon, required this.iconColor, required this.label, required this.value, required this.isDark, required this.context});

  @override
  Widget build(BuildContext _) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(shape: BoxShape.circle, color: iconColor.withOpacity(0.12)),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: textPrimary(context))),
                Text(label, style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
              ],
            ),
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
  final bool isDark;
  final BuildContext context;
  const _ChartCard({required this.title, required this.subtitle, required this.child, required this.isDark, required this.context});

  @override
  Widget build(BuildContext _) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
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
              Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: textPrimary(context))),
              Text(subtitle, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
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
  final bool isDark;
  final BuildContext context;
  const _AchievementBadge({required this.icon, required this.color, required this.label, required this.unlocked, required this.isDark, required this.context});

  @override
  Widget build(BuildContext _) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: unlocked ? color.withOpacity(0.14) : Colors.black.withOpacity(0.07),
            ),
            child: Icon(icon, color: unlocked ? color : Colors.black.withOpacity(0.25), size: 22),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: unlocked ? textPrimary(context) : textSecondaryColor(context)),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
          if (!unlocked) ...[
            const SizedBox(height: 3),
            Text('Locked', style: TextStyle(fontSize: 10, color: textSecondaryColor(context))),
          ] else ...[
            const SizedBox(height: 3),
            const Text('✓', style: TextStyle(fontSize: 10, color: AppColors.green)),
          ],
        ],
      ),
    );
  }
}

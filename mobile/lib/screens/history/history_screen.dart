import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/workouts_provider.dart';
import '../../theme/app_theme.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workouts = ref.watch(workoutsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: const Icon(Icons.chevron_left_rounded, size: 26, color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('Workout history', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: workouts.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.red))),
                data: (list) {
                  if (list.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fitness_center_rounded, size: 48, color: AppColors.textSecondary),
                          SizedBox(height: 12),
                          Text('No workouts yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          SizedBox(height: 4),
                          Text('Complete your first workout to see it here.', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                        ],
                      ),
                    );
                  }

                  // Group by date
                  final Map<String, List<dynamic>> grouped = {};
                  for (final w in list) {
                    final date = (w as Map<String, dynamic>)['date'] as String? ?? '';
                    grouped.putIfAbsent(date, () => []).add(w);
                  }
                  final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: dates.length,
                    itemBuilder: (context, i) {
                      final date = dates[i];
                      final items = grouped[date]!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8, top: 18),
                            child: Text(_formatDate(date), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                          ),
                          ...items.map((w) => _WorkoutCard(workout: w as Map<String, dynamic>)),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${months[d.month - 1]} ${d.day}';
  }
}

class _WorkoutCard extends StatelessWidget {
  final Map<String, dynamic> workout;
  const _WorkoutCard({required this.workout});

  @override
  Widget build(BuildContext context) {
    final sets = (workout['sets'] as List? ?? []).cast<Map<String, dynamic>>();
    final kcal = (workout['calories_burned'] as num?)?.toInt() ?? 0;
    final durSec = (workout['duration_sec'] as num?)?.toInt() ?? 0;
    final durStr = durSec >= 60 ? '${durSec ~/ 60}m' : '${durSec}s';

    // Collect unique exercise names
    final exercises = sets
        .map((s) => s['exercise_name'] as String?)
        .where((n) => n != null && n!.isNotEmpty)
        .map((n) => n!)
        .toSet()
        .toList();

    final totalReps = sets.fold<int>(0, (s, ws) => s + ((ws['reps'] as num?)?.toInt() ?? 0));
    final avgForm = sets.isEmpty
        ? null
        : sets
              .where((s) => s['form_score'] != null)
              .fold<double>(0, (s, ws) => s + (ws['form_score'] as num).toDouble()) /
            sets.where((s) => s['form_score'] != null).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.fitness_center_rounded, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercises.isNotEmpty ? _capitalize(exercises.first) : 'Workout',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${sets.length} sets · $totalReps reps',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: const Color(0x0F3C3C43)),
          const SizedBox(height: 12),
          Row(
            children: [
              _Chip(Icons.local_fire_department_rounded, '$kcal kcal', AppColors.orange),
              const SizedBox(width: 10),
              _Chip(Icons.access_time_rounded, durStr, AppColors.primary),
              if (avgForm != null && avgForm > 0) ...[
                const SizedBox(width: 10),
                _Chip(Icons.auto_awesome_rounded, '${avgForm.toStringAsFixed(0)}% form', AppColors.green),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s.replaceAll('_', ' ').split(' ').map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _Chip(this.icon, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';

class _Exercise {
  final String id;
  final String name;
  final String muscles;
  final String difficulty;
  final double met;
  final int kcal;
  final int sets;
  final int repsGoal;
  final bool recommended;

  const _Exercise({
    required this.id,
    required this.name,
    required this.muscles,
    required this.difficulty,
    required this.met,
    required this.kcal,
    this.sets = 3,
    this.repsGoal = 12,
    this.recommended = false,
  });
}

const _exercises = [
  _Exercise(id: 'squats', name: 'Squats', muscles: 'Legs, glutes, core', difficulty: 'Beginner', met: 5.0, kcal: 90, sets: 3, recommended: true),
  _Exercise(id: 'push_ups', name: 'Push-ups', muscles: 'Chest, triceps, shoulders', difficulty: 'Beginner', met: 4.0, kcal: 70, repsGoal: 10),
  _Exercise(id: 'lunges', name: 'Lunges', muscles: 'Quads, hamstrings, glutes', difficulty: 'Beginner', met: 4.5, kcal: 80),
  _Exercise(id: 'plank', name: 'Plank', muscles: 'Core, shoulders, back', difficulty: 'Beginner', met: 3.5, kcal: 45, repsGoal: 3),
  _Exercise(id: 'burpees', name: 'Burpees', muscles: 'Full body, cardio', difficulty: 'Hard', met: 8.0, kcal: 140, repsGoal: 8),
  _Exercise(id: 'arm_raises', name: 'Arm raises', muscles: 'Deltoids, traps', difficulty: 'Beginner', met: 3.0, kcal: 40),
];

class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  String _search = '';
  String _filter = 'All'; // All, Beginner, Hard

  List<_Exercise> get _filtered {
    return _exercises.where((e) {
      final matchSearch = _search.isEmpty ||
          e.name.toLowerCase().contains(_search.toLowerCase()) ||
          e.muscles.toLowerCase().contains(_search.toLowerCase());
      final matchFilter = _filter == 'All' || e.difficulty == _filter;
      return matchSearch && matchFilter;
    }).toList();
  }

  void _showModeSheet(BuildContext context, _Exercise ex, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(ex.name, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text('${ex.sets} sets · ${ex.repsGoal} reps · ~${ex.kcal} kcal', style: TextStyle(fontSize: 14, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary)),
            const SizedBox(height: 24),
            _ModeButton(
              icon: Icons.videocam_rounded,
              label: 'AI Coach',
              subtitle: 'Camera detects reps & form in real time',
              color: AppColors.primary,
              isDark: isDark,
              onTap: () { Navigator.pop(context); context.go('/live?exercise=${ex.id}'); },
            ),
            const SizedBox(height: 12),
            _ModeButton(
              icon: Icons.touch_app_rounded,
              label: 'Manual',
              subtitle: 'Tap to count reps yourself',
              color: AppColors.green,
              isDark: isDark,
              onTap: () { Navigator.pop(context); context.go('/manual?exercise=${ex.id}'); },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: bgColor(context),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.go('/home'),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: Icon(Icons.chevron_left_rounded, size: 26, color: textPrimary(context)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Exercises', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56, color: textPrimary(context))),
                  ),
                  GestureDetector(
                    onTap: () => context.go('/build-workout'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, size: 16, color: Colors.white),
                          SizedBox(width: 4),
                          Text('Build', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  style: TextStyle(color: textPrimary(context)),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    icon: Icon(Icons.search_rounded, size: 18, color: textSecondaryColor(context)),
                    hintText: 'Search exercises',
                    hintStyle: TextStyle(fontSize: 16, color: textSecondaryColor(context)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Beginner', 'Hard'].map((f) {
                    final active = _filter == f;
                    return GestureDetector(
                      onTap: () => setState(() => _filter = f),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : (isDark ? AppColors.darkCard : Colors.white),
                          borderRadius: BorderRadius.circular(20),
                          border: active ? null : Border.all(color: Colors.black.withOpacity(0.1)),
                        ),
                        child: Text(
                          f,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : textSecondaryColor(context),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text('No exercises found', style: TextStyle(fontSize: 16, color: textSecondaryColor(context))),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final ex = filtered[i];
                        return _ExerciseRow(
                          exercise: ex,
                          isDark: isDark,
                          onTap: () => _showModeSheet(context, ex, isDark),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  final _Exercise exercise;
  final bool isDark;
  final VoidCallback onTap;
  const _ExerciseRow({required this.exercise, required this.isDark, required this.onTap});

  Color get _difficultyColor {
    switch (exercise.difficulty) {
      case 'Hard': return AppColors.red;
      case 'Medium': return AppColors.orange;
      default: return AppColors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final estMinutes = ((exercise.sets * exercise.repsGoal) / 12 * 2.5).ceil();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
        ),
        child: Row(
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: AppColors.primary.withOpacity(0.1),
              ),
              child: Icon(_iconForExercise(exercise.id), color: AppColors.primary, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(exercise.name, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: textPrimary(context))),
                      if (exercise.recommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x1A2F7DF6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('AI pick', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(exercise.muscles, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _Tag(exercise.difficulty, _difficultyColor),
                      const SizedBox(width: 6),
                      _Tag('${exercise.sets}×${exercise.repsGoal}', AppColors.primary),
                      const SizedBox(width: 6),
                      _Tag('~${estMinutes}min', AppColors.textSecondary),
                      const SizedBox(width: 6),
                      _Tag('${exercise.kcal} kcal', AppColors.orange),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: textSecondaryColor(context), size: 22),
          ],
        ),
      ),
    );
  }

  IconData _iconForExercise(String id) {
    switch (id) {
      case 'squats': return Icons.person_rounded;
      case 'push_ups': return Icons.fitness_center_rounded;
      case 'lunges': return Icons.directions_walk_rounded;
      case 'plank': return Icons.horizontal_rule_rounded;
      case 'burpees': return Icons.bolt_rounded;
      case 'arm_raises': return Icons.accessibility_new_rounded;
      default: return Icons.sports_gymnastics_rounded;
    }
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;
  const _ModeButton({required this.icon, required this.label, required this.subtitle, required this.color, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.6), size: 22),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color == AppColors.textSecondary ? textSecondaryColor(context) : color)),
    );
  }
}

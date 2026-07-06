import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';

class _Exercise {
  final String id;
  final String name;
  final String muscles;
  final double met;
  final int kcal;
  final bool recommended;

  const _Exercise({
    required this.id,
    required this.name,
    required this.muscles,
    required this.met,
    required this.kcal,
    this.recommended = false,
  });
}

const _exercises = [
  _Exercise(id: 'squats', name: 'Squats', muscles: 'Legs, glutes', met: 5.0, kcal: 90, recommended: true),
  _Exercise(id: 'push_ups', name: 'Push-ups', muscles: 'Chest, triceps', met: 4.0, kcal: 70),
  _Exercise(id: 'lunges', name: 'Lunges', muscles: 'Legs', met: 4.5, kcal: 80),
  _Exercise(id: 'plank', name: 'Plank', muscles: 'Core', met: 3.5, kcal: 45),
  _Exercise(id: 'burpees', name: 'Burpees', muscles: 'Full body', met: 8.0, kcal: 140),
  _Exercise(id: 'arm_raises', name: 'Arm raises', muscles: 'Shoulders', met: 3.0, kcal: 40),
];

class ExercisesScreen extends StatelessWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                    onTap: () => context.go('/home'),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: const Icon(Icons.chevron_left_rounded, size: 26, color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Exercises',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: _exercises.length,
                itemBuilder: (context, i) {
                  final ex = _exercises[i];
                  return _ExerciseRow(
                    exercise: ex,
                    onTap: () => context.go('/live?exercise=${ex.id}'),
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
  final VoidCallback onTap;
  const _ExerciseRow({required this.exercise, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE9EDF4), Color(0xFFEFF2F7)],
                ),
              ),
              child: Icon(
                _iconForExercise(exercise.id),
                color: AppColors.primary,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        exercise.name,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      if (exercise.recommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x1A2F7DF6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Recommended',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${exercise.muscles} · MET ${exercise.met} · ~${exercise.kcal} kcal',
                    style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0x4D3C3C43), size: 22),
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

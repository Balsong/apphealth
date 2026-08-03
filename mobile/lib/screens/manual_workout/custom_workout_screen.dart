import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/exercises_provider.dart';
import '../../theme/app_theme.dart';

class _Selected {
  final Exercise exercise;
  int sets;
  int reps;
  _Selected({required this.exercise, this.sets = 3, this.reps = 12});
}

class CustomWorkoutScreen extends ConsumerStatefulWidget {
  const CustomWorkoutScreen({super.key});

  @override
  ConsumerState<CustomWorkoutScreen> createState() => _CustomWorkoutScreenState();
}

class _CustomWorkoutScreenState extends ConsumerState<CustomWorkoutScreen> {
  String _search = '';
  String _bodyPartFilter = 'All';
  final List<_Selected> _selected = [];

  static const _bodyParts = [
    'All', 'back', 'cardio', 'chest', 'lower arms',
    'lower legs', 'neck', 'shoulders', 'upper arms', 'upper legs', 'waist',
  ];

  List<Exercise> _filtered(List<Exercise> all) {
    return all.where((e) {
      final q = _search.toLowerCase();
      final matchQ = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          e.target.toLowerCase().contains(q) ||
          e.bodyPart.toLowerCase().contains(q) ||
          e.equipment.toLowerCase().contains(q);
      final matchBp = _bodyPartFilter == 'All' || e.bodyPart == _bodyPartFilter;
      return matchQ && matchBp;
    }).toList();
  }

  bool _isSelected(Exercise e) => _selected.any((s) => s.exercise.id == e.id);

  void _toggle(Exercise ex) {
    HapticFeedback.selectionClick();
    setState(() {
      final idx = _selected.indexWhere((s) => s.exercise.id == ex.id);
      if (idx >= 0) {
        _selected.removeAt(idx);
      } else {
        _selected.add(_Selected(exercise: ex));
      }
    });
  }

  void _showConfigSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ConfigSheet(
        selected: _selected,
        onStart: _startWorkout,
      ),
    );
  }

  void _startWorkout() {
    if (_selected.isEmpty) return;
    Navigator.pop(context);
    context.go(
      '/manual?exercise=${_selected.first.exercise.name}'
      '&exercises=${_selected.map((s) => '${s.exercise.name}:${s.sets}:${s.reps}').join(',')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final exercisesAsync = ref.watch(exercisesProvider);

    return Scaffold(
      backgroundColor: bgColor(context),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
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
                    child: Text('Build Workout', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: textPrimary(context))),
                  ),
                  if (_selected.isNotEmpty)
                    GestureDetector(
                      onTap: _showConfigSheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('Start (${_selected.length})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Search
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
                    hintText: 'Search 1300+ exercises',
                    hintStyle: TextStyle(fontSize: 15, color: textSecondaryColor(context)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Body part filter
            SizedBox(
              height: 36,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _bodyParts.length,
                itemBuilder: (_, i) {
                  final bp = _bodyParts[i];
                  final active = _bodyPartFilter == bp;
                  return GestureDetector(
                    onTap: () => setState(() => _bodyPartFilter = bp),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : (isDark ? AppColors.darkCard : Colors.white),
                        borderRadius: BorderRadius.circular(18),
                        border: active ? null : Border.all(color: Colors.black.withOpacity(0.1)),
                      ),
                      child: Text(
                        bp == 'All' ? 'All' : _capitalize(bp),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : textSecondaryColor(context),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Selected strip
            if (_selected.isNotEmpty)
              Container(
                height: 44,
                margin: const EdgeInsets.only(bottom: 6),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _selected.length,
                  itemBuilder: (_, i) {
                    final s = _selected[i];
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.exercise.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _toggle(s.exercise),
                            child: const Icon(Icons.close_rounded, size: 14, color: AppColors.primary),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

            // Exercise list
            Expanded(
              child: exercisesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e', style: TextStyle(color: textSecondaryColor(context)))),
                data: (all) {
                  final filtered = _filtered(all);
                  if (filtered.isEmpty) {
                    return Center(child: Text('No exercises found', style: TextStyle(color: textSecondaryColor(context))));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final ex = filtered[i];
                      final sel = _isSelected(ex);
                      return _ExerciseItem(
                        exercise: ex,
                        selected: sel,
                        isDark: isDark,
                        onTap: () => _toggle(ex),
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

  String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _ExerciseItem extends StatelessWidget {
  final Exercise exercise;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ExerciseItem({required this.exercise, required this.selected, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withOpacity(0.08)
              : (isDark ? AppColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: selected
              ? Border.all(color: AppColors.primary.withOpacity(0.4), width: 1.5)
              : Border.all(color: Colors.transparent),
          boxShadow: selected
              ? []
              : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                selected ? Icons.check_rounded : _iconFor(exercise.bodyPart),
                color: selected ? Colors.white : AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary(context))),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (exercise.target.isNotEmpty) exercise.target,
                      if (exercise.equipment.isNotEmpty) exercise.equipment,
                    ].join(' · '),
                    style: TextStyle(fontSize: 12, color: textSecondaryColor(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (exercise.bodyPart.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: _bodyPartColor(exercise.bodyPart).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  exercise.bodyPart,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _bodyPartColor(exercise.bodyPart)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String bodyPart) {
    switch (bodyPart) {
      case 'chest': return Icons.fitness_center_rounded;
      case 'back': return Icons.accessibility_rounded;
      case 'shoulders': return Icons.sports_handball_rounded;
      case 'upper arms': case 'lower arms': return Icons.sports_gymnastics_rounded;
      case 'upper legs': case 'lower legs': return Icons.directions_walk_rounded;
      case 'waist': return Icons.self_improvement_rounded;
      case 'cardio': return Icons.directions_run_rounded;
      case 'neck': return Icons.airline_seat_recline_normal_rounded;
      default: return Icons.sports_rounded;
    }
  }

  Color _bodyPartColor(String bodyPart) {
    switch (bodyPart) {
      case 'chest': return AppColors.primary;
      case 'back': return const Color(0xFF8B5CF6);
      case 'shoulders': return const Color(0xFFF59E0B);
      case 'upper arms': case 'lower arms': return AppColors.orange;
      case 'upper legs': case 'lower legs': return AppColors.green;
      case 'waist': return const Color(0xFFEC4899);
      case 'cardio': return AppColors.red;
      default: return AppColors.textSecondary;
    }
  }
}

class _ConfigSheet extends StatefulWidget {
  final List<_Selected> selected;
  final VoidCallback onStart;
  const _ConfigSheet({required this.selected, required this.onStart});

  @override
  State<_ConfigSheet> createState() => _ConfigSheetState();
}

class _ConfigSheetState extends State<_ConfigSheet> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.black.withOpacity(0.15), borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Text('Configure Sets & Reps', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimary(context))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: widget.selected.length,
              itemBuilder: (_, i) {
                final s = widget.selected[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(s.exercise.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary(context))),
                      ),
                      _Stepper(
                        label: 'sets',
                        value: s.sets,
                        onDec: () => setState(() { if (s.sets > 1) s.sets--; }),
                        onInc: () => setState(() { if (s.sets < 10) s.sets++; }),
                      ),
                      const SizedBox(width: 12),
                      _Stepper(
                        label: 'reps',
                        value: s.reps,
                        onDec: () => setState(() { if (s.reps > 1) s.reps--; }),
                        onInc: () => setState(() { if (s.reps < 50) s.reps++; }),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: GestureDetector(
              onTap: widget.onStart,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text('Start Workout', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final String label;
  final int value;
  final VoidCallback onDec;
  final VoidCallback onInc;
  const _Stepper({required this.label, required this.value, required this.onDec, required this.onInc});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: textSecondaryColor(context))),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: onDec,
              child: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.remove_rounded, size: 16, color: AppColors.primary),
              ),
            ),
            SizedBox(
              width: 32,
              child: Center(child: Text('$value', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
            ),
            GestureDetector(
              onTap: onInc,
              child: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

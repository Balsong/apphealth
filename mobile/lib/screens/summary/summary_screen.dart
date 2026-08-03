import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/prs_provider.dart';
import '../../providers/workouts_provider.dart';
import '../../theme/app_theme.dart';

class SummaryScreen extends ConsumerStatefulWidget {
  final int reps;
  final double kcal;
  final int durationSec;
  final String exerciseName;
  final double formScore;

  const SummaryScreen({
    super.key,
    required this.reps,
    required this.kcal,
    required this.durationSec,
    required this.exerciseName,
    this.formScore = 92,
  });

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  bool _logged = false;
  bool _isPR = false;

  @override
  void initState() {
    super.initState();
    _logWorkout();
  }

  Future<void> _logWorkout() async {
    if (widget.reps == 0) return;
    try {
      await ref.read(workoutsProvider.notifier).log({
        'exercise_name': widget.exerciseName,
        'sets': [
          {
            'reps': widget.reps,
            'duration_sec': widget.durationSec,
            'calories_burned': widget.kcal,
            'form_score': widget.formScore.round(),
          }
        ],
      });
      if (mounted) setState(() => _logged = true);

      // Check PRs
      await ref.read(prsProvider.notifier).build();
      final prs = ref.read(prsProvider).valueOrNull ?? [];
      final pr = prs.where((p) => (p as Map)['exercise_name'] == widget.exerciseName).firstOrNull;
      if (pr != null && mounted) {
        final prReps = ((pr as Map)['max_reps'] as num?)?.toInt() ?? 0;
        if (widget.reps >= prReps) {
          setState(() => _isPR = true);
        }
      }
    } catch (_) {
      // Non-fatal
    }
  }

  String get _durationStr {
    final m = widget.durationSec ~/ 60;
    final s = widget.durationSec % 60;
    return '${m}m ${s}s';
  }

  String get _displayName {
    switch (widget.exerciseName) {
      case 'push_ups': return 'Push-ups';
      case 'lunges': return 'Lunges';
      case 'plank': return 'Plank';
      case 'burpees': return 'Burpees';
      case 'arm_raises': return 'Arm raises';
      default: return 'Squats';
    }
  }

  Future<void> _share() async {
    try {
      await Share.share(
        'Completed $_displayName: ${widget.reps} reps · ${widget.kcal.toStringAsFixed(1)} kcal burned · $_durationStr\n#FORMA',
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formPct = (widget.formScore / 100).clamp(0.0, 1.0);
    final formColor = widget.formScore >= 85
        ? AppColors.green
        : widget.formScore >= 65
            ? AppColors.orange
            : AppColors.red;

    return Scaffold(
      backgroundColor: bgColor(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 34, 24, 36),
          child: Column(
            children: [
              // Success icon
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 500),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 88, height: 88,
                  decoration: const BoxDecoration(color: Color(0x1F23B26D), shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, color: AppColors.green, size: 42),
                ),
              ),
              const SizedBox(height: 18),
              Text('Great work!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56, color: textPrimary(context)), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text('$_displayName · set complete', style: TextStyle(fontSize: 16, color: textSecondaryColor(context)), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_logged)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                      child: const Text('Saved', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
                    ),
                  if (_isPR)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.emoji_events_rounded, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text('New PR!', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 26),

              _StatsCard(reps: widget.reps, kcal: widget.kcal, durationStr: _durationStr, isDark: isDark, context: context),
              const SizedBox(height: 16),

              // Form score card
              Container(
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Average form', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary(context))),
                        Text(
                          '${widget.formScore.toStringAsFixed(0)}%',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: formColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: formPct,
                        backgroundColor: Colors.black.withOpacity(0.1),
                        valueColor: AlwaysStoppedAnimation(formColor),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _formFeedback(widget.formScore),
                      style: TextStyle(fontSize: 13, color: textSecondaryColor(context), height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _share,
                      child: Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                          border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                        ),
                        alignment: Alignment.center,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.share_outlined, color: AppColors.primary, size: 18),
                            SizedBox(width: 8),
                            Text('Share', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.primary)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.go('/home'),
                      child: Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                          boxShadow: const [BoxShadow(color: AppColors.primaryShadow, blurRadius: 24, offset: Offset(0, 10))],
                        ),
                        alignment: Alignment.center,
                        child: const Text('Done', style: AppTextStyles.button),
                      ),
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

  String _formFeedback(double score) {
    if (score >= 90) return 'Excellent form! Your technique was consistent throughout the set.';
    if (score >= 75) return 'Good form overall. Focus on depth and alignment for the last reps.';
    if (score >= 60) return 'Decent effort. Keep your core tight and control the movement.';
    return 'Form needs work. Try slower reps and focus on proper alignment.';
  }
}

class _StatsCard extends StatelessWidget {
  final int reps;
  final double kcal;
  final String durationStr;
  final bool isDark;
  final BuildContext context;
  const _StatsCard({required this.reps, required this.kcal, required this.durationStr, required this.isDark, required this.context});

  @override
  Widget build(BuildContext _) {
    return Container(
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
          _StatRow(label: 'Reps', value: '$reps', first: true, isDark: isDark, ctx: context),
          _StatRow(label: 'Sets', value: '1', isDark: isDark, ctx: context),
          _StatRow(label: 'Burned', value: '${kcal.toStringAsFixed(1)} kcal', valueColor: AppColors.orange, isDark: isDark, ctx: context),
          _StatRow(label: 'Time', value: durationStr, last: true, isDark: isDark, ctx: context),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool first;
  final bool last;
  final bool isDark;
  final BuildContext ctx;
  const _StatRow({required this.label, required this.value, this.valueColor, this.first = false, this.last = false, required this.isDark, required this.ctx});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: Color(0x143C3C43))),
        borderRadius: BorderRadius.vertical(
          top: first ? const Radius.circular(AppRadius.cardLg) : Radius.zero,
          bottom: last ? const Radius.circular(AppRadius.cardLg) : Radius.zero,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 16, color: textSecondaryColor(ctx))),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: valueColor ?? textPrimary(ctx))),
        ],
      ),
    );
  }
}

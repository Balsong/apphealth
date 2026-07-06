import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_theme.dart';

class OnboardScreen extends ConsumerStatefulWidget {
  const OnboardScreen({super.key});

  @override
  ConsumerState<OnboardScreen> createState() => _OnboardScreenState();
}

class _OnboardScreenState extends ConsumerState<OnboardScreen> {
  int _step = 0;

  // Step 1: goal
  String _goal = 'lose_weight';

  // Step 2: activity
  String _activityLevel = 'light';

  // Step 3: credentials
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).register(email, password);
      // Save goal + activity (best-effort — user can update later)
      try {
        await ref.read(userProvider.notifier).save({
          'goal': _goal,
          'activity_level': _activityLevel,
        });
      } catch (_) {}
      if (mounted) context.go('/home');
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundAlt,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 38),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back / header
              _BackButton(
                onTap: _step == 0 ? () => context.go('/welcome') : () => setState(() => _step--),
              ),
              const SizedBox(height: 24),

              // Step indicator
              Row(
                children: List.generate(3, (i) => Expanded(
                  child: Container(
                    margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= _step ? AppColors.primary : Colors.black.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                )),
              ),
              const SizedBox(height: 22),

              Text(
                'STEP ${_step + 1} OF 3',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),

              // Step content
              if (_step == 0) _StepGoal(selected: _goal, onSelect: (v) => setState(() => _goal = v)),
              if (_step == 1) _StepActivity(selected: _activityLevel, onSelect: (v) => setState(() => _activityLevel = v)),
              if (_step == 2) _StepSignUp(
                emailCtrl: _emailCtrl,
                passwordCtrl: _passwordCtrl,
                error: _error,
              ),

              const Spacer(),

              if (_step < 2)
                Text(
                  _step == 0
                      ? "We'll calculate your daily calorie target for this goal."
                      : 'More active = higher calorie allowance.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.black.withOpacity(0.5)),
                ),
              const SizedBox(height: 14),

              GestureDetector(
                onTap: _loading ? null : () {
                  if (_step < 2) {
                    setState(() => _step++);
                  } else {
                    _finish();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 54,
                  decoration: BoxDecoration(
                    color: _loading ? AppColors.primary.withOpacity(0.6) : AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    boxShadow: const [BoxShadow(color: AppColors.primaryShadow, blurRadius: 24, offset: Offset(0, 10))],
                  ),
                  alignment: Alignment.center,
                  child: _loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Text(_step < 2 ? 'Continue' : 'Create account', style: AppTextStyles.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Step 1: Goal ─────────────────────────────────────────────────────────────

const _goals = [
  ('lose_weight', 'Lose weight', 'Calorie deficit and cardio', AppColors.primary, Color(0x1A2F7DF6), Icons.trending_down_rounded),
  ('maintain', 'Stay in shape', 'Balance and consistency', AppColors.green, Color(0x1F23B26D), Icons.remove_rounded),
  ('build_muscle', 'Build muscle', 'Surplus and strength work', AppColors.orange, Color(0x1FF0843C), Icons.fitness_center_rounded),
];

class _StepGoal extends StatelessWidget {
  final String selected;
  final void Function(String) onSelect;
  const _StepGoal({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("What's your goal?", style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
        const SizedBox(height: 22),
        for (final (id, title, sub, color, bg, icon) in _goals) ...[
          _GoalCard(
            id: id, title: title, subtitle: sub,
            iconColor: color, iconBg: bg, icon: icon,
            selected: selected == id,
            onTap: () => onSelect(id),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  final String id;
  final String title;
  final String subtitle;
  final Color iconColor;
  final Color iconBg;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _GoalCard({
    required this.id, required this.title, required this.subtitle,
    required this.iconColor, required this.iconBg, required this.icon,
    required this.selected, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: selected ? iconColor : Colors.transparent, width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? iconColor : Colors.transparent,
                border: Border.all(color: selected ? iconColor : Colors.black.withOpacity(0.2), width: 2),
              ),
              child: selected ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Step 2: Activity ─────────────────────────────────────────────────────────

const _activities = [
  ('sedentary', 'Sedentary', 'Desk job, little movement', Icons.chair_rounded),
  ('light', 'Light', '1–3 workouts/week', Icons.directions_walk_rounded),
  ('moderate', 'Moderate', '3–5 workouts/week', Icons.directions_run_rounded),
  ('active', 'Active', '6–7 workouts/week', Icons.sports_rounded),
  ('very_active', 'Very active', 'Twice a day or physical job', Icons.bolt_rounded),
];

class _StepActivity extends StatelessWidget {
  final String selected;
  final void Function(String) onSelect;
  const _StepActivity({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Activity level', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
        const SizedBox(height: 22),
        for (final (id, title, sub, icon) in _activities) ...[
          GestureDetector(
            onTap: () => onSelect(id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: selected == id ? AppColors.primary : Colors.transparent, width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected == id ? AppColors.primary.withOpacity(0.12) : Colors.black.withOpacity(0.06),
                    ),
                    child: Icon(icon, color: selected == id ? AppColors.primary : AppColors.textSecondary, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(sub, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    ],
                  ),
                  const Spacer(),
                  if (selected == id)
                    Container(
                      width: 20, height: 20,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 13),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

// ─── Step 3: Sign up ──────────────────────────────────────────────────────────

class _StepSignUp extends StatelessWidget {
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final String? error;
  const _StepSignUp({required this.emailCtrl, required this.passwordCtrl, this.error});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Create account', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
        const SizedBox(height: 6),
        const Text('Your data stays private and on-device.', style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
        const SizedBox(height: 28),
        _Field(label: 'Email', ctrl: emailCtrl, keyboard: TextInputType.emailAddress),
        const SizedBox(height: 12),
        _Field(label: 'Password', ctrl: passwordCtrl, obscure: true),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: const TextStyle(fontSize: 14, color: AppColors.red)),
        ],
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final bool obscure;
  final TextInputType? keyboard;
  const _Field({required this.label, required this.ctrl, this.obscure = false, this.keyboard});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        keyboardType: keyboard,
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      ),
    );
  }
}

// ─── Back button ──────────────────────────────────────────────────────────────

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
        ),
        child: const Icon(Icons.chevron_left_rounded, size: 26, color: AppColors.textPrimary),
      ),
    );
  }
}

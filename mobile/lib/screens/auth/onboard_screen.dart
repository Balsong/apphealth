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

  // Step 2: gender
  String _gender = 'male';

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
          'gender': _gender,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.backgroundAlt,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 38),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back / header
              _BackButton(
                isDark: isDark,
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
                      color: i <= _step ? AppColors.primary : (isDark ? Colors.white.withOpacity(0.14) : Colors.black.withOpacity(0.14)),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                )),
              ),
              const SizedBox(height: 22),

              Text(
                'STEP ${_step + 1} OF 3',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
              ),
              const SizedBox(height: 6),

              // Step content
              if (_step == 0) _StepGoal(selected: _goal, onSelect: (v) => setState(() => _goal = v), isDark: isDark),
              if (_step == 1) _StepGender(selected: _gender, onSelect: (v) => setState(() => _gender = v), isDark: isDark),
              if (_step == 2) _StepSignUp(
                emailCtrl: _emailCtrl,
                passwordCtrl: _passwordCtrl,
                error: _error,
                isDark: isDark,
              ),

              const Spacer(),

              if (_step < 2)
                Text(
                  _step == 0
                      ? "We'll calculate your daily calorie target for this goal."
                      : 'Used with your goal to calculate your metabolic rate.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: isDark ? AppColors.darkTextSecondary : Colors.black.withOpacity(0.5)),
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
  final bool isDark;
  const _StepGoal({required this.selected, required this.onSelect, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("What's your goal?", style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
        const SizedBox(height: 22),
        for (final (id, title, sub, color, bg, icon) in _goals) ...[
          _GoalCard(
            id: id, title: title, subtitle: sub,
            iconColor: color, iconBg: bg, icon: icon,
            selected: selected == id,
            onTap: () => onSelect(id),
            isDark: isDark,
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
  final bool isDark;
  const _GoalCard({
    required this.id, required this.title, required this.subtitle,
    required this.iconColor, required this.iconBg, required this.icon,
    required this.selected, required this.onTap, required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.darkCard : Colors.white;
    final borderColor = selected ? iconColor : Colors.transparent;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final subColor = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: borderColor, width: 2),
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
                  Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: textColor)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 14, color: subColor)),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? iconColor : Colors.transparent,
                border: Border.all(color: selected ? iconColor : (isDark ? Colors.white.withOpacity(0.25) : Colors.black.withOpacity(0.2)), width: 2),
              ),
              child: selected ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Step 2: Gender ───────────────────────────────────────────────────────────

class _StepGender extends StatelessWidget {
  final String selected;
  final void Function(String) onSelect;
  final bool isDark;
  const _StepGender({required this.selected, required this.onSelect, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("What's your biological sex?", style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: _GenderCard(id: 'male', label: 'Male', icon: Icons.male_rounded, accentColor: AppColors.primary, selected: selected == 'male', onTap: () => onSelect('male'), isDark: isDark)),
            const SizedBox(width: 12),
            Expanded(child: _GenderCard(id: 'female', label: 'Female', icon: Icons.female_rounded, accentColor: const Color(0xFFD6538C), selected: selected == 'female', onTap: () => onSelect('female'), isDark: isDark)),
          ],
        ),
      ],
    );
  }
}

class _GenderCard extends StatelessWidget {
  final String id;
  final String label;
  final IconData icon;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;
  const _GenderCard({required this.id, required this.label, required this.icon, required this.accentColor, required this.selected, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: selected ? accentColor.withOpacity(0.1) : (isDark ? AppColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(AppRadius.cardLg),
          border: Border.all(color: selected ? accentColor : Colors.transparent, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 52, color: selected ? accentColor : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary)),
            const SizedBox(height: 10),
            Text(label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: selected ? accentColor : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary))),
          ],
        ),
      ),
    );
  }
}

// ─── Step 3: Sign up ──────────────────────────────────────────────────────────

class _StepSignUp extends StatelessWidget {
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final String? error;
  final bool isDark;
  const _StepSignUp({required this.emailCtrl, required this.passwordCtrl, this.error, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Create account', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
        const SizedBox(height: 6),
        Text('Your data stays private and on-device.', style: TextStyle(fontSize: 16, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary)),
        const SizedBox(height: 28),
        _Field(label: 'Email', ctrl: emailCtrl, keyboard: TextInputType.emailAddress, isDark: isDark),
        const SizedBox(height: 12),
        _Field(label: 'Password', ctrl: passwordCtrl, obscure: true, isDark: isDark),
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
  final bool isDark;
  const _Field({required this.label, required this.ctrl, this.obscure = false, this.keyboard, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        keyboardType: keyboard,
        style: TextStyle(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          labelStyle: TextStyle(color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary, fontSize: 14),
        ),
      ),
    );
  }
}

// ─── Back button ──────────────────────────────────────────────────────────────

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isDark;
  const _BackButton({required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
        ),
        child: Icon(Icons.chevron_left_rounded, size: 26, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
      ),
    );
  }
}

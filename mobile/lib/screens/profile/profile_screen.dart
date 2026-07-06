import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_theme.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: user.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.red))),
          data: (u) => _ProfileBody(user: u),
        ),
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  final Map<String, dynamic> user;
  const _ProfileBody({required this.user});

  String get _name {
    final n = user['name'] as String?;
    if (n != null && n.isNotEmpty) return n;
    return (user['email'] as String? ?? '').split('@').first;
  }

  String get _initial => _name.isNotEmpty ? _name[0].toUpperCase() : 'A';

  String _goalLabel(String? g) {
    switch (g) {
      case 'lose_weight': return 'Lose weight';
      case 'build_muscle': return 'Build muscle';
      default: return 'Stay in shape';
    }
  }

  void _showWeightSheet(BuildContext context, WidgetRef ref, double? current) {
    final ctrl = TextEditingController(text: current != null ? current.toStringAsFixed(1) : '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 38, height: 5, decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), borderRadius: BorderRadius.circular(3))),
              ),
              const SizedBox(height: 18),
              const Text('Update weight', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
                ),
                child: TextField(
                  controller: ctrl,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    labelText: 'Weight (kg)',
                    labelStyle: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                    suffixText: 'kg',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
                  if (val == null || val <= 0) return;
                  await ref.read(userProvider.notifier).save({'weight_kg': val});
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    boxShadow: const [BoxShadow(color: AppColors.primaryShadow, blurRadius: 24, offset: Offset(0, 10))],
                  ),
                  alignment: Alignment.center,
                  child: const Text('Save', style: AppTextStyles.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weight = (user['weight_kg'] as num?)?.toDouble();
    final height = (user['height_cm'] as num?)?.toInt();
    final bmr = (user['bmr'] as num?)?.toInt();
    final tdee = (user['tdee'] as num?)?.toInt();
    final target = (user['daily_calorie_target'] as num?)?.toInt();
    final goal = user['goal'] as String?;

    int? age;
    final dob = user['date_of_birth'] as String?;
    if (dob != null) {
      final d = DateTime.tryParse(dob);
      if (d != null) age = DateTime.now().year - d.year;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Profile', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56)),
          const SizedBox(height: 22),

          // Avatar + name
          Row(
            children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2F7DF6), Color(0xFF1A5BBF)],
                  ),
                  boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Center(child: Text(_initial, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white))),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF2F7DF6), Color(0xFF5A9FF8)]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_goalLabel(goal), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Stats row
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showWeightSheet(context, ref, weight),
                    child: _StatsCell(
                      label: 'Weight',
                      value: weight != null ? '${weight.toStringAsFixed(1)} kg' : '—',
                      tappable: true,
                    ),
                  ),
                ),
                const _VertDivider(),
                Expanded(child: _StatsCell(label: 'Height', value: height != null ? '$height cm' : '—')),
                const _VertDivider(),
                Expanded(child: _StatsCell(label: 'Age', value: age != null ? '$age' : '—')),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // BMR/TDEE/Target
          if (bmr != null || tdee != null || target != null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.cardLg),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1)),
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 28, offset: const Offset(0, 12)),
                ],
              ),
              child: Column(
                children: [
                  if (bmr != null) _MetabolicRow(label: 'BMR', value: '$bmr kcal', icon: Icons.favorite_outline_rounded, iconColor: AppColors.red),
                  if (bmr != null && (tdee != null || target != null))
                    Container(margin: const EdgeInsets.symmetric(vertical: 10), height: 1, color: const Color(0x113C3C43)),
                  if (tdee != null) _MetabolicRow(label: 'TDEE', value: '$tdee kcal', icon: Icons.bolt_rounded, iconColor: AppColors.orange),
                  if (tdee != null && target != null)
                    Container(margin: const EdgeInsets.symmetric(vertical: 10), height: 1, color: const Color(0x113C3C43)),
                  if (target != null) _MetabolicRow(label: 'Daily target', value: '$target kcal', icon: Icons.flag_rounded, iconColor: AppColors.primary),
                ],
              ),
            ),
          const SizedBox(height: 22),

          const Text('Settings', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          _SettingsList(),
          const SizedBox(height: 20),

          // Log out
          GestureDetector(
            onTap: () async {
              await ref.read(authProvider.notifier).logout();
              // router redirect handles navigation
            },
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.button),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
              ),
              alignment: Alignment.center,
              child: const Text('Log out', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.red)),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCell extends StatelessWidget {
  final String label;
  final String value;
  final bool tappable;
  const _StatsCell({required this.label, required this.value, this.tappable = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            if (tappable) ...[
              const SizedBox(width: 4),
              const Icon(Icons.edit_rounded, size: 13, color: AppColors.primary),
            ],
          ],
        ),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _VertDivider extends StatelessWidget {
  const _VertDivider();

  @override
  Widget build(BuildContext context) => Container(width: 1, height: 36, color: const Color(0x113C3C43));
}

class _MetabolicRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  const _MetabolicRow({required this.label, required this.value, required this.icon, required this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(shape: BoxShape.circle, color: iconColor.withOpacity(0.1)),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 14),
        Text(label, style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SettingsList extends StatelessWidget {
  final _items = const [
    (Icons.flag_rounded, 'Goal & metrics', 'Update weight, height, activity'),
    (Icons.notifications_none_rounded, 'Notifications', 'Daily reminders on'),
    (Icons.lock_outline_rounded, 'Privacy', 'Video stays on device'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        children: List.generate(_items.length, (i) {
          final (icon, title, sub) = _items[i];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: i < _items.length - 1 ? const Border(bottom: BorderSide(color: Color(0x113C3C43))) : null,
            ),
            child: Row(
              children: [
                Icon(icon, size: 22, color: AppColors.textSecondary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(sub, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0x4D3C3C43)),
              ],
            ),
          );
        }),
      ),
    );
  }
}

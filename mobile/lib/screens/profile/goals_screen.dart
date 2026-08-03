import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/user_provider.dart';
import '../../theme/app_theme.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  String? _goal;
  String? _activityLevel;
  bool _saving = false;

  static const _goals = [
    ('lose_weight', 'Lose weight', Icons.trending_down_rounded, AppColors.primary),
    ('build_muscle', 'Build muscle', Icons.fitness_center_rounded, AppColors.orange),
    ('stay_fit', 'Stay in shape', Icons.favorite_rounded, AppColors.green),
  ];

  static const _activities = [
    ('sedentary', 'Sedentary', 'Little or no exercise'),
    ('light', 'Light', '1–3 days/week'),
    ('moderate', 'Moderate', '3–5 days/week'),
    ('active', 'Very active', '6–7 days/week'),
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(userProvider).valueOrNull ?? {};
    _weightCtrl.text = (user['weight_kg'] as num?)?.toStringAsFixed(1) ?? '';
    _heightCtrl.text = (user['height_cm'] as num?)?.toString() ?? '';
    _goal = user['goal'] as String?;
    _activityLevel = user['activity_level'] as String?;
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final body = <String, dynamic>{};
    final w = double.tryParse(_weightCtrl.text.replaceAll(',', '.'));
    final h = int.tryParse(_heightCtrl.text);
    if (w != null && w > 0) body['weight_kg'] = w;
    if (h != null && h > 0) body['height_cm'] = h;
    if (_goal != null) body['goal'] = _goal;
    if (_activityLevel != null) body['activity_level'] = _activityLevel;
    await ref.read(userProvider.notifier).save(body);
    setState(() => _saving = false);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor(context),
      body: SafeArea(
        child: Column(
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
                        color: cardColor(context),
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: Icon(Icons.chevron_left_rounded, size: 26, color: textPrimary(context)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Goal & metrics', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary(context))),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Body stats
                    Text('Body metrics', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textSecondaryColor(context))),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: cardColor(context),
                        borderRadius: BorderRadius.circular(AppRadius.cardLg),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
                      ),
                      child: Column(
                        children: [
                          _InputRow(
                            label: 'Weight',
                            suffix: 'kg',
                            controller: _weightCtrl,
                            formatter: FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                            isFirst: true,
                            context: context,
                          ),
                          Container(height: 1, color: Colors.black.withOpacity(0.06)),
                          _InputRow(
                            label: 'Height',
                            suffix: 'cm',
                            controller: _heightCtrl,
                            formatter: FilteringTextInputFormatter.digitsOnly,
                            isLast: true,
                            context: context,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Goal
                    Text('My goal', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textSecondaryColor(context))),
                    const SizedBox(height: 8),
                    Column(
                      children: _goals.map((g) {
                        final (id, label, icon, color) = g;
                        final active = _goal == id;
                        return GestureDetector(
                          onTap: () => setState(() => _goal = id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: active ? color.withOpacity(0.08) : cardColor(context),
                              borderRadius: BorderRadius.circular(AppRadius.card),
                              border: Border.all(color: active ? color : Colors.transparent, width: 2),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40, height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: active ? color.withOpacity(0.15) : Colors.black.withOpacity(0.06),
                                  ),
                                  child: Icon(icon, color: active ? color : textSecondaryColor(context), size: 20),
                                ),
                                const SizedBox(width: 14),
                                Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary(context))),
                                const Spacer(),
                                if (active)
                                  Container(
                                    width: 22, height: 22,
                                    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 14),
                                  )
                                else
                                  Container(
                                    width: 22, height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.black.withOpacity(0.2), width: 1.5),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),

                    // Activity level
                    Text('Activity level', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textSecondaryColor(context))),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: cardColor(context),
                        borderRadius: BorderRadius.circular(AppRadius.cardLg),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
                      ),
                      child: Column(
                        children: List.generate(_activities.length, (i) {
                          final (id, label, sub) = _activities[i];
                          final active = _activityLevel == id;
                          return GestureDetector(
                            onTap: () => setState(() => _activityLevel = id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                border: i < _activities.length - 1 ? const Border(bottom: BorderSide(color: Color(0x113C3C43))) : null,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(label, style: TextStyle(fontSize: 16, color: textPrimary(context), fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
                                        const SizedBox(height: 2),
                                        Text(sub, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
                                      ],
                                    ),
                                  ),
                                  if (active)
                                    const Icon(Icons.check_rounded, color: AppColors.primary, size: 20)
                                  else
                                    Icon(Icons.circle_outlined, color: textSecondaryColor(context), size: 20),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 28),

                    GestureDetector(
                      onTap: _saving ? null : _save,
                      child: Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                          boxShadow: const [BoxShadow(color: AppColors.primaryShadow, blurRadius: 24, offset: Offset(0, 10))],
                        ),
                        alignment: Alignment.center,
                        child: _saving
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Save changes', style: AppTextStyles.button),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InputRow extends StatelessWidget {
  final String label;
  final String suffix;
  final TextEditingController controller;
  final TextInputFormatter formatter;
  final bool isFirst;
  final bool isLast;
  final BuildContext context;

  const _InputRow({
    required this.label,
    required this.suffix,
    required this.controller,
    required this.formatter,
    this.isFirst = false,
    this.isLast = false,
    required this.context,
  });

  @override
  Widget build(BuildContext _) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 16, color: textSecondaryColor(context))),
          const Spacer(),
          SizedBox(
            width: 100,
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [formatter],
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary(context)),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '—',
                hintStyle: TextStyle(color: textSecondaryColor(context)),
                suffixText: suffix,
                suffixStyle: TextStyle(fontSize: 16, color: textSecondaryColor(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../api/api_client.dart';
import '../../providers/food_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_theme.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  bool _sheetOpen = false;
  String _currentMeal = 'lunch';

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final entries = ref.watch(foodEntriesProvider);
    final eatenCal = ref.watch(caloriesEatenProvider);
    final user = ref.watch(userProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goalCal = user.maybeWhen(
      data: (u) => (u['daily_calorie_target'] as num?)?.toInt() ?? 1900,
      orElse: () => 1900,
    );
    final burnedCal = 200;
    final remaining = goalCal - eatenCal + burnedCal;
    final ringPct = (eatenCal / goalCal).clamp(0.0, 1.0);

    final today = DateTime.now();
    final isToday = selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;

    // Calculate real macros from entries
    double totalProtein = 0, totalFat = 0, totalCarbs = 0;
    entries.whenData((list) {
      for (final e in list) {
        final m = e as Map<String, dynamic>;
        totalProtein += (m['protein_g'] as num?)?.toDouble() ?? 0;
        totalFat += (m['fat_g'] as num?)?.toDouble() ?? 0;
        totalCarbs += (m['carbs_g'] as num?)?.toDouble() ?? 0;
      }
    });

    return Scaffold(
      backgroundColor: bgColor(context),
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with date navigation
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Nutrition',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56, color: textPrimary(context)),
                      ),
                      Row(
                        children: [
                          _DateNavBtn(
                            icon: Icons.chevron_left_rounded,
                            onTap: () => ref.read(selectedDateProvider.notifier).state =
                                selectedDate.subtract(const Duration(days: 1)),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: isToday ? null : () => ref.read(selectedDateProvider.notifier).state = DateTime.now(),
                            child: Text(
                              isToday ? 'Today' : _dateLabel(selectedDate),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isToday ? textSecondaryColor(context) : AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          _DateNavBtn(
                            icon: Icons.chevron_right_rounded,
                            onTap: isToday ? null : () => ref.read(selectedDateProvider.notifier).state =
                                selectedDate.add(const Duration(days: 1)),
                            disabled: isToday,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  _CalorieRingCard(
                    remaining: remaining,
                    goalCal: goalCal,
                    eatenCal: eatenCal,
                    burnedCal: burnedCal,
                    ringPct: ringPct,
                    proteinG: totalProtein,
                    fatG: totalFat,
                    carbsG: totalCarbs,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),

                  // Food diary
                  entries.when(
                    loading: () => const Center(child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    )),
                    error: (_, __) => const SizedBox(),
                    data: (list) {
                      final breakfast = list.where((e) => (e as Map)['meal'] == 'breakfast').toList();
                      final lunch = list.where((e) => (e as Map)['meal'] == 'lunch').toList();
                      final dinner = list.where((e) => (e as Map)['meal'] == 'dinner').toList();
                      final snack = list.where((e) => (e as Map)['meal'] == 'snack').toList();
                      return Column(
                        children: [
                          _MealSection(title: 'Breakfast', entries: breakfast, onAdd: () => _openSheet('breakfast'), isDark: isDark),
                          const SizedBox(height: 14),
                          _MealSection(title: 'Lunch', entries: lunch, onAdd: () => _openSheet('lunch'), isDark: isDark),
                          const SizedBox(height: 14),
                          _MealSection(title: 'Dinner', entries: dinner, onAdd: () => _openSheet('dinner'), isDark: isDark),
                          if (snack.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _MealSection(title: 'Snack', entries: snack, onAdd: () => _openSheet('snack'), isDark: isDark),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // FAB
          Positioned(
            right: 20,
            bottom: 90,
            child: GestureDetector(
              onTap: () => _openSheet('lunch'),
              child: Container(
                width: 56, height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x662F7DF6), blurRadius: 24, offset: Offset(0, 10))],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
              ),
            ),
          ),

          // Sheet backdrop + sheet
          if (_sheetOpen) ...[
            GestureDetector(
              onTap: () => setState(() => _sheetOpen = false),
              child: Container(color: Colors.black.withOpacity(0.4)),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: _AddFoodSheet(
                initialMeal: _currentMeal,
                onClose: () => setState(() => _sheetOpen = false),
                onAdd: (name, kcal, proteinG, fatG, carbsG, mealType, grams) async {
                  await ref.read(foodEntriesProvider.notifier).add({
                    'food_name': name,
                    'calories': kcal.toDouble(),
                    'meal': mealType,
                    'date': _isoDate(),
                    'grams': grams,
                    'protein_g': proteinG,
                    'fat_g': fatG,
                    'carbs_g': carbsG,
                  });
                  if (mounted) setState(() => _sheetOpen = false);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openSheet(String meal) {
    _currentMeal = meal;
    setState(() => _sheetOpen = true);
  }

  String _dateLabel(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}';
  }

  String _isoDate() {
    final d = ref.read(selectedDateProvider);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}

class _DateNavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool disabled;
  const _DateNavBtn({required this.icon, this.onTap, this.disabled = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        width: 28, height: 28,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.06),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: disabled ? textSecondaryColor(context).withOpacity(0.4) : textSecondaryColor(context)),
      ),
    );
  }
}

// ─── Calorie ring card ────────────────────────────────────────────────────────

class _CalorieRingCard extends StatelessWidget {
  final int remaining;
  final int goalCal;
  final int eatenCal;
  final int burnedCal;
  final double ringPct;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final bool isDark;

  const _CalorieRingCard({
    required this.remaining,
    required this.goalCal,
    required this.eatenCal,
    required this.burnedCal,
    required this.ringPct,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // Macro goals (rough approximation based on calorie target)
    final proteinGoal = (goalCal * 0.30 / 4).round();
    final fatGoal = (goalCal * 0.28 / 9).round();
    final carbsGoal = (goalCal * 0.42 / 4).round();

    return Container(
      padding: const EdgeInsets.all(22),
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
          Row(
            children: [
              SizedBox(
                width: 142, height: 142,
                child: CustomPaint(
                  painter: _DonutPainter(
                    proteinPct: proteinG / proteinGoal.clamp(1, 9999),
                    fatPct: fatG / fatGoal.clamp(1, 9999),
                    carbsPct: carbsG / carbsGoal.clamp(1, 9999),
                    ringPct: ringPct,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$remaining',
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: textPrimary(context)),
                        ),
                        Text('kcal left', style: TextStyle(fontSize: 12, color: textSecondaryColor(context))),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 22),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RingLabel('Goal', '$goalCal', AppColors.textPrimary, context),
                  const SizedBox(height: 14),
                  _RingLabel('Eaten', '$eatenCal', AppColors.primary, context),
                  const SizedBox(height: 14),
                  _RingLabel('Burned', '$burnedCal', AppColors.orange, context),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.black.withOpacity(0.08)),
          const SizedBox(height: 16),
          Row(
            children: [
              _MacroBar('Protein', proteinG.toInt(), proteinGoal, AppColors.primary),
              const SizedBox(width: 14),
              _MacroBar('Fat', fatG.toInt(), fatGoal, AppColors.orange),
              const SizedBox(width: 14),
              _MacroBar('Carbs', carbsG.toInt(), carbsGoal, AppColors.green),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double proteinPct;
  final double fatPct;
  final double carbsPct;
  final double ringPct;
  const _DonutPainter({required this.proteinPct, required this.fatPct, required this.carbsPct, required this.ringPct});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    // Background track
    canvas.drawCircle(center, radius, paint..color = Colors.black.withOpacity(0.1));

    // If no macros tracked yet, show plain calorie ring
    if (proteinPct == 0 && fatPct == 0 && carbsPct == 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * ringPct.clamp(0, 1),
        false,
        paint..color = AppColors.primary,
      );
      return;
    }

    // Draw macro segments
    final totalCalFromMacros = proteinPct + fatPct + carbsPct;
    final p = proteinPct / totalCalFromMacros.clamp(0.001, 9999);
    final f = fatPct / totalCalFromMacros.clamp(0.001, 9999);
    final c = carbsPct / totalCalFromMacros.clamp(0.001, 9999);

    double start = -math.pi / 2;
    void arc(double frac, Color color) {
      if (frac <= 0) return;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start, 2 * math.pi * frac * ringPct.clamp(0, 1), false, paint..color = color);
      start += 2 * math.pi * frac * ringPct.clamp(0, 1);
    }

    arc(p, AppColors.primary);
    arc(f, AppColors.orange);
    arc(c, AppColors.green);
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.proteinPct != proteinPct || old.fatPct != fatPct || old.carbsPct != carbsPct || old.ringPct != ringPct;
}

class _RingLabel extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final BuildContext ctx;
  const _RingLabel(this.label, this.value, this.color, this.ctx);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: textSecondaryColor(ctx))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: color == AppColors.textPrimary ? textPrimary(ctx) : color)),
      ],
    );
  }
}

class _MacroBar extends StatelessWidget {
  final String label;
  final int current;
  final int goal;
  final Color color;
  const _MacroBar(this.label, this.current, this.goal, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
              Text('${current}g', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0,
              backgroundColor: Colors.black.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Meal section ─────────────────────────────────────────────────────────────

class _MealSection extends ConsumerWidget {
  final String title;
  final List<dynamic> entries;
  final VoidCallback onAdd;
  final bool isDark;
  const _MealSection({required this.title, required this.entries, required this.onAdd, required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalKcal = entries.fold<int>(0, (s, e) => s + ((e as Map)['calories'] as num? ?? 0).toInt());
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary(context))),
            Row(
              children: [
                Text('$totalKcal kcal', style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: onAdd,
                  child: const Text('+ Add', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
            ),
            child: Row(
              children: [
                Text('Nothing yet', style: TextStyle(fontSize: 16, color: textSecondaryColor(context))),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
            ),
            child: Column(
              children: List.generate(entries.length, (i) {
                final e = entries[i] as Map<String, dynamic>;
                final id = e['id'] as String?;
                return Dismissible(
                  key: Key(id ?? '$i'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: AppColors.red.withOpacity(0.15),
                      borderRadius: i == 0 && entries.length == 1
                          ? BorderRadius.circular(AppRadius.card)
                          : i == 0
                              ? const BorderRadius.vertical(top: Radius.circular(AppRadius.card))
                              : i == entries.length - 1
                                  ? const BorderRadius.vertical(bottom: Radius.circular(AppRadius.card))
                                  : BorderRadius.zero,
                    ),
                    child: const Icon(Icons.delete_rounded, color: AppColors.red),
                  ),
                  onDismissed: (_) {
                    if (id != null) {
                      ref.read(foodEntriesProvider.notifier).delete(id);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      border: i < entries.length - 1
                          ? BorderSide(color: Colors.black.withOpacity(0.06)) == BorderSide.none
                              ? null
                              : const Border(bottom: BorderSide(color: Color(0x113C3C43)))
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e['food_name'] as String? ?? '', style: TextStyle(fontSize: 16, color: textPrimary(context))),
                            const SizedBox(height: 2),
                            Text(
                              '${(e['grams'] as num?)?.toInt() ?? 100} g'
                              '${(e['protein_g'] as num?) != null ? " · ${(e['protein_g'] as num).toInt()}g P" : ""}',
                              style: TextStyle(fontSize: 13, color: textSecondaryColor(context)),
                            ),
                          ],
                        ),
                        Text(
                          '${(e['calories'] as num?)?.toInt() ?? 0} kcal',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary(context).withOpacity(0.7)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

// ─── Add food bottom sheet ────────────────────────────────────────────────────

class _AddFoodSheet extends ConsumerStatefulWidget {
  final String initialMeal;
  final VoidCallback onClose;
  final Future<void> Function(String name, double kcal, double proteinG, double fatG, double carbsG, String mealType, double grams) onAdd;
  const _AddFoodSheet({required this.initialMeal, required this.onClose, required this.onAdd});

  @override
  ConsumerState<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends ConsumerState<_AddFoodSheet> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  late String _meal;
  bool _adding = false;
  bool _scanning = false;
  String? _barcodeError;

  @override
  void initState() {
    super.initState();
    _meal = widget.initialMeal;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<double?> _showGramsDialog(BuildContext ctx, String name) async {
    final ctrl = TextEditingController(text: '100');
    final result = await showDialog<double>(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        title: Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Grams',
            suffixText: 'g',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final g = double.tryParse(ctrl.text.replaceAll(',', '.'));
              Navigator.pop(dCtx, g != null && g > 0 ? g : null);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return result;
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(foodSearchProvider.notifier).search(q);
    });
  }

  Future<void> _onBarcode(String code) async {
    setState(() { _scanning = false; _barcodeError = null; });
    try {
      final product = await apiClient.getFoodByBarcode(code);
      final name = product['name'] as String? ?? '';
      final kcal = (product['calories_per_100g'] as num?)?.toDouble() ?? 0;
      final protein = (product['protein_g_per_100g'] as num?)?.toDouble() ?? 0;
      final fat = (product['fat_g_per_100g'] as num?)?.toDouble() ?? 0;
      final carbs = (product['carbs_g_per_100g'] as num?)?.toDouble() ?? 0;
      if (name.isEmpty) {
        setState(() => _barcodeError = 'Product not found');
        return;
      }
      await widget.onAdd(name, kcal, protein, fat, carbs, _meal, 100.0);
    } catch (_) {
      setState(() => _barcodeError = 'Product not found for barcode $code');
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(foodSearchProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: MediaQuery.of(context).size.height * (_scanning ? 0.65 : 0.78),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : AppColors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 14),
          Container(width: 38, height: 5, decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), borderRadius: BorderRadius.circular(3))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Add food', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: textPrimary(context))),
                GestureDetector(
                  onTap: widget.onClose,
                  child: const Text('Done', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ),
              ],
            ),
          ),

          // Meal picker
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['breakfast', 'lunch', 'dinner', 'snack'].map((m) {
                  final active = _meal == m;
                  return GestureDetector(
                    onTap: () => setState(() => _meal = m),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : Colors.black.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${m[0].toUpperCase()}${m.substring(1)}',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: active ? Colors.white : textSecondaryColor(context)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Search bar + barcode button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: _onSearch,
                      style: TextStyle(color: textPrimary(context)),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        icon: Icon(Icons.search_rounded, size: 18, color: textSecondaryColor(context)),
                        hintText: 'Search · Open Food Facts',
                        hintStyle: TextStyle(fontSize: 16, color: textSecondaryColor(context)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => setState(() { _scanning = !_scanning; _barcodeError = null; }),
                  child: Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: _scanning ? AppColors.primary : Colors.black.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.qr_code_scanner_rounded, color: _scanning ? Colors.white : AppColors.primary, size: 22),
                  ),
                ),
              ],
            ),
          ),
          if (_barcodeError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Text(_barcodeError!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
            ),
          const SizedBox(height: 12),

          // Barcode scanner view
          if (_scanning)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.cardLg),
                  child: MobileScanner(
                    onDetect: (capture) {
                      final code = capture.barcodes.firstOrNull?.rawValue;
                      if (code != null) _onBarcode(code);
                    },
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: results.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.red))),
                data: (list) {
                  if (list.isEmpty && _searchCtrl.text.isNotEmpty) {
                    return Center(child: Text('No results', style: TextStyle(color: textSecondaryColor(context))));
                  }
                  if (list.isEmpty) {
                    return Center(child: Text('Type to search foods', style: TextStyle(color: textSecondaryColor(context))));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final item = list[i] as Map<String, dynamic>;
                      final name = item['name'] as String? ?? '';
                      final kcal = (item['calories_per_100g'] as num?)?.toDouble() ?? 0;
                      final protein = (item['protein_g_per_100g'] as num?)?.toDouble() ?? 0;
                      final fat = (item['fat_g_per_100g'] as num?)?.toDouble() ?? 0;
                      final carbs = (item['carbs_g_per_100g'] as num?)?.toDouble() ?? 0;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(AppRadius.cardSm),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: textPrimary(context))),
                                  const SizedBox(height: 2),
                                  Text(
                                    '100g · P:${protein.toInt()}g · F:${fat.toInt()}g · C:${carbs.toInt()}g · ${kcal.toInt()} kcal',
                                    style: TextStyle(fontSize: 13, color: textSecondaryColor(context)),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: _adding ? null : () async {
                                final grams = await _showGramsDialog(context, name);
                                if (grams == null) return;
                                setState(() => _adding = true);
                                final factor = grams / 100.0;
                                await widget.onAdd(name, kcal * factor, protein * factor, fat * factor, carbs * factor, _meal, grams);
                                setState(() => _adding = false);
                              },
                              child: Container(
                                width: 30, height: 30,
                                decoration: const BoxDecoration(color: Color(0x1F2F7DF6), shape: BoxShape.circle),
                                child: const Icon(Icons.add_rounded, color: AppColors.primary, size: 18),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

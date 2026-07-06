import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(foodEntriesProvider);
    final eatenCal = ref.watch(caloriesEatenProvider);
    final user = ref.watch(userProvider);
    final goalCal = user.maybeWhen(
      data: (u) => (u['daily_calorie_target'] as num?)?.toInt() ?? 1900,
      orElse: () => 1900,
    );
    final burnedCal = 200; // TODO: wire to caloriesBurnedTodayProvider when needed
    final remaining = goalCal - eatenCal + burnedCal;
    final ringPct = (eatenCal / goalCal).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Nutrition', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.56)),
                      Text(_dateLabel(), style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 18),

                  _CalorieRingCard(
                    remaining: remaining,
                    goalCal: goalCal,
                    eatenCal: eatenCal,
                    burnedCal: burnedCal,
                    ringPct: ringPct,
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
                          if (breakfast.isNotEmpty) ...[
                            _MealSection(title: 'Breakfast', entries: breakfast, onAdd: () => _openSheet('breakfast')),
                            const SizedBox(height: 18),
                          ],
                          _MealSection(title: 'Lunch', entries: lunch, onAdd: () => _openSheet('lunch')),
                          const SizedBox(height: 18),
                          if (dinner.isNotEmpty || snack.isNotEmpty) ...[
                            _MealSection(title: 'Dinner', entries: dinner, onAdd: () => _openSheet('dinner')),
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
                onClose: () => setState(() => _sheetOpen = false),
                onAdd: (name, kcal, mealType) async {
                  await ref.read(foodEntriesProvider.notifier).add({
                    'food_name': name,
                    'calories': kcal.toDouble(),
                    'meal': mealType,
                    'date': _isoDate(),
                    'grams': 100.0,
                    'protein_g': 0.0,
                    'fat_g': 0.0,
                    'carbs_g': 0.0,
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

  String _currentMeal = 'lunch';
  void _openSheet(String meal) {
    _currentMeal = meal;
    setState(() => _sheetOpen = true);
  }

  String _dateLabel() {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.day}';
  }

  String _isoDate() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}

// ─── Calorie ring card ────────────────────────────────────────────────────────

class _CalorieRingCard extends StatelessWidget {
  final int remaining;
  final int goalCal;
  final int eatenCal;
  final int burnedCal;
  final double ringPct;
  const _CalorieRingCard({required this.remaining, required this.goalCal, required this.eatenCal, required this.burnedCal, required this.ringPct});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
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
          Row(
            children: [
              SizedBox(
                width: 142, height: 142,
                child: CustomPaint(
                  painter: _RingPainter(pct: ringPct),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$remaining', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
                        const Text('kcal left', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 22),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RingLabel('Goal', '$goalCal', AppColors.textPrimary),
                  const SizedBox(height: 14),
                  _RingLabel('Eaten', '$eatenCal', AppColors.primary),
                  const SizedBox(height: 14),
                  _RingLabel('Burned', '$burnedCal', AppColors.orange),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.black.withOpacity(0.08)),
          const SizedBox(height: 16),
          Row(
            children: [
              _MacroBar('Protein', 78, 130, AppColors.primary),
              const SizedBox(width: 14),
              _MacroBar('Fat', 42, 70, AppColors.orange),
              const SizedBox(width: 14),
              _MacroBar('Carbs', 150, 250, AppColors.green),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double pct;
  const _RingPainter({required this.pct});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    canvas.drawCircle(center, radius, Paint()
      ..color = Colors.black.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * pct,
      false,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.pct != pct;
}

class _RingLabel extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _RingLabel(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: color)),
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
              Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              Text('$current/$goal', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: current / goal,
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

class _MealSection extends StatelessWidget {
  final String title;
  final List<dynamic> entries;
  final VoidCallback onAdd;
  const _MealSection({required this.title, required this.entries, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final totalKcal = entries.fold<int>(0, (s, e) => s + ((e as Map)['calories'] as num? ?? 0).toInt());
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            GestureDetector(
              onTap: onAdd,
              child: const Text('+ Add', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
            ),
            child: Row(
              children: [
                const Text('Nothing yet', style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
                const Spacer(),
                Text('$totalKcal kcal', style: const TextStyle(fontSize: 15, color: AppColors.textSecondary)),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
            ),
            child: Column(
              children: List.generate(entries.length, (i) {
                final e = entries[i] as Map;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: i < entries.length - 1
                        ? const Border(bottom: BorderSide(color: Color(0x113C3C43)))
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e['food_name'] as String? ?? '', style: const TextStyle(fontSize: 16)),
                          const SizedBox(height: 2),
                          Text('${(e['grams'] as num?)?.toInt() ?? 100} g', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ],
                      ),
                      Text(
                        '${(e['calories'] as num?)?.toInt() ?? 0}',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black.withOpacity(0.7)),
                      ),
                    ],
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
  final VoidCallback onClose;
  final Future<void> Function(String name, int kcal, String mealType) onAdd;
  const _AddFoodSheet({required this.onClose, required this.onAdd});

  @override
  ConsumerState<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends ConsumerState<_AddFoodSheet> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _meal = 'lunch';
  bool _adding = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(foodSearchProvider.notifier).search(q);
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(foodSearchProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                const Text('Add food', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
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
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.textSecondary),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearch,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  icon: Icon(Icons.search_rounded, size: 18, color: AppColors.textSecondary),
                  hintText: 'Search · Open Food Facts',
                  hintStyle: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Results
          Expanded(
            child: results.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.red))),
              data: (list) {
                if (list.isEmpty && _searchCtrl.text.isNotEmpty) {
                  return const Center(child: Text('No results', style: TextStyle(color: AppColors.textSecondary)));
                }
                if (list.isEmpty) {
                  return const Center(child: Text('Type to search foods', style: TextStyle(color: AppColors.textSecondary)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final item = list[i] as Map<String, dynamic>;
                    final name = item['name'] as String? ?? '';
                    final kcal = (item['calories_per_100g'] as num?)?.toInt() ?? 0;
                    final protein = (item['protein_g_per_100g'] as num?)?.toInt() ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.cardSm),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 2, offset: const Offset(0, 1))],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42, height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              gradient: const LinearGradient(colors: [Color(0xFFE9EDF4), Color(0xFFEFF2F7)]),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 2),
                                Text('100 g · ${protein}g protein · $kcal kcal', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: _adding ? null : () async {
                              setState(() => _adding = true);
                              await widget.onAdd(name, kcal, _meal);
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

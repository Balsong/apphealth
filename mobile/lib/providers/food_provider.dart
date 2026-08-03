import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../db/daos/food_dao.dart';
import 'database_provider.dart';

final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

final foodEntriesProvider =
    AsyncNotifierProvider<FoodNotifier, List<dynamic>>(FoodNotifier.new);

class FoodNotifier extends AsyncNotifier<List<dynamic>> {
  @override
  Future<List<dynamic>> build() async {
    final date = ref.watch(selectedDateProvider);
    final dao = ref.read(databaseProvider).foodDao;

    // 1. Return cached data immediately if available
    final cached = await dao.getForDate(_dateStr(date));
    if (cached.isNotEmpty) {
      state = AsyncValue.data(cached.map(FoodDao.toMap).toList());
    }

    // 2. Fetch from network and update cache
    try {
      final fresh = await apiClient.getFood(date);
      final companions = fresh
          .cast<Map<String, dynamic>>()
          .map(FoodDao.fromMap)
          .toList();
      await dao.replaceForDate(_dateStr(date), companions);
      return fresh;
    } catch (_) {
      // Network failed — return cache (already set above) or empty
      return cached.map(FoodDao.toMap).toList();
    }
  }

  Future<void> add(Map<String, dynamic> body) async {
    await apiClient.logFood(body);
    // Optimistically insert into cache so UI updates immediately
    final date = ref.read(selectedDateProvider);
    final dao = ref.read(databaseProvider).foodDao;
    await dao.insertOne(FoodDao.fromMap({...body, 'date': _dateStr(date)}));
    ref.invalidateSelf();
  }

  Future<void> delete(String id) async {
    await apiClient.deleteFood(id);
    ref.invalidateSelf();
  }

  String _dateStr(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
}

// Total calories eaten today (derived)
final caloriesEatenProvider = Provider<int>((ref) {
  return ref.watch(foodEntriesProvider).maybeWhen(
        data: (entries) => entries.fold<int>(
          0,
          (s, e) => s + ((e as Map<String, dynamic>)['calories'] as num? ?? 0).toInt(),
        ),
        orElse: () => 0,
      );
});

final foodSearchProvider =
    AsyncNotifierProvider<FoodSearchNotifier, List<dynamic>>(FoodSearchNotifier.new);

class FoodSearchNotifier extends AsyncNotifier<List<dynamic>> {
  @override
  Future<List<dynamic>> build() async => [];

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      state = const AsyncValue.data([]);
      return;
    }
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => apiClient.searchFood(query));
  }

  void clear() => state = const AsyncValue.data([]);
}

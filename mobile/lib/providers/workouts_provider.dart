import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../db/daos/workouts_dao.dart';
import 'database_provider.dart';

final workoutsProvider =
    AsyncNotifierProvider<WorkoutsNotifier, List<dynamic>>(WorkoutsNotifier.new);

class WorkoutsNotifier extends AsyncNotifier<List<dynamic>> {
  @override
  Future<List<dynamic>> build() async {
    final dao = ref.read(databaseProvider).workoutsDao;
    final now = DateTime.now();
    final fromStr = '${now.year}-${now.month.toString().padLeft(2,'0')}-01';
    final toStr = _dateStr(now);

    // 1. Show cached data immediately
    final cached = await dao.getForRange(fromStr, toStr);
    if (cached.isNotEmpty) {
      state = AsyncValue.data(cached.map(WorkoutsDao.toMap).toList());
    }

    // 2. Fetch from network and refresh cache
    try {
      final fresh = await apiClient.getWorkouts(
        from: DateTime(now.year, now.month, 1),
        to: now,
      );
      final companions = fresh
          .cast<Map<String, dynamic>>()
          .map(WorkoutsDao.fromMap)
          .toList();
      await dao.replaceAll(companions);
      return fresh;
    } catch (_) {
      return cached.map(WorkoutsDao.toMap).toList();
    }
  }

  Future<void> log(Map<String, dynamic> body) async {
    await apiClient.logWorkout(body);
    // Insert into local cache immediately
    final dao = ref.read(databaseProvider).workoutsDao;
    final now = DateTime.now();
    await dao.insertOne(WorkoutsDao.fromMap({...body, 'date': _dateStr(now)}));
    ref.invalidateSelf();
  }

  Future<void> delete(String id) async {
    await apiClient.deleteWorkout(id);
    ref.invalidateSelf();
  }

  String _dateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
}

// Total calories burned this month
final caloriesBurnedProvider = Provider<int>((ref) {
  return ref.watch(workoutsProvider).maybeWhen(
        data: (workouts) => workouts.fold<int>(
          0,
          (s, w) =>
              s + ((w as Map<String, dynamic>)['calories_burned'] as num? ?? 0).toInt(),
        ),
        orElse: () => 0,
      );
});

// Today's burned calories
final caloriesBurnedTodayProvider = Provider<int>((ref) {
  final today = DateTime.now();
  return ref.watch(workoutsProvider).maybeWhen(
        data: (workouts) => workouts.where((w) {
          final raw = (w as Map<String, dynamic>)['date'] as String?;
          if (raw == null) return false;
          final d = DateTime.tryParse(raw);
          return d != null &&
              d.year == today.year &&
              d.month == today.month &&
              d.day == today.day;
        }).fold<int>(
          0,
          (s, w) =>
              s + ((w as Map<String, dynamic>)['calories_burned'] as num? ?? 0).toInt(),
        ),
        orElse: () => 0,
      );
});

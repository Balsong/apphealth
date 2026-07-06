import 'package:drift/drift.dart';
import '../app_database.dart';

part 'workouts_dao.g.dart';

@DriftAccessor(tables: [WorkoutEntries])
class WorkoutsDao extends DatabaseAccessor<AppDatabase> with _$WorkoutsDaoMixin {
  WorkoutsDao(super.db);

  Future<List<WorkoutEntry>> getAll() => select(db.workoutEntries).get();

  Future<List<WorkoutEntry>> getForRange(String from, String to) =>
      (select(db.workoutEntries)
            ..where((t) => t.date.isBiggerOrEqualValue(from) & t.date.isSmallerOrEqualValue(to))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .get();

  Future<void> replaceAll(List<WorkoutEntriesCompanion> rows) {
    return transaction(() async {
      await delete(db.workoutEntries).go();
      await db.workoutEntries.insertAll(rows, mode: InsertMode.insertOrReplace);
    });
  }

  Future<void> insertOne(WorkoutEntriesCompanion row) =>
      db.workoutEntries.insertOne(row, mode: InsertMode.insertOrReplace);

  static WorkoutEntriesCompanion fromMap(Map<String, dynamic> w) {
    // Aggregate sets to get totals
    final sets = (w['sets'] as List<dynamic>?) ?? [];
    final totalReps = sets.fold<int>(0, (s, e) => s + ((e as Map<String,dynamic>)['reps'] as num? ?? 0).toInt());
    final totalSets = sets.length;
    final durationSec = sets.fold<int>(0, (s, e) => s + ((e as Map<String,dynamic>)['duration_sec'] as num? ?? 0).toInt());
    final calories = sets.fold<double>(0, (s, e) => s + ((e as Map<String,dynamic>)['calories_burned'] as num? ?? 0).toDouble());
    final formAvg = sets.isEmpty ? null : sets.fold<double>(0, (s, e) => s + ((e as Map<String,dynamic>)['form_score'] as num? ?? 0).toDouble()) / sets.length;

    return WorkoutEntriesCompanion(
      id: Value(w['id'] as String? ?? '${w['exercise_name']}_${w['date']}'),
      date: Value(w['date'] as String? ?? ''),
      exerciseName: Value(w['exercise_name'] as String? ?? ''),
      totalReps: Value(totalReps > 0 ? totalReps : (w['total_reps'] as num? ?? 0).toInt()),
      totalSets: Value(totalSets > 0 ? totalSets : (w['total_sets'] as num? ?? 1).toInt()),
      durationSec: Value(durationSec > 0 ? durationSec : (w['duration_sec'] as num? ?? 0).toInt()),
      caloriesBurned: Value(calories > 0 ? calories : (w['calories_burned'] as num? ?? 0).toDouble()),
      formScore: Value(formAvg ?? (w['form_score'] as num?)?.toDouble()),
    );
  }

  static Map<String, dynamic> toMap(WorkoutEntry w) => {
    'id': w.id,
    'date': w.date,
    'exercise_name': w.exerciseName,
    'total_reps': w.totalReps,
    'total_sets': w.totalSets,
    'duration_sec': w.durationSec,
    'calories_burned': w.caloriesBurned,
    'form_score': w.formScore,
  };
}

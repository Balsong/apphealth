import 'package:drift/drift.dart';
import '../app_database.dart';

part 'food_dao.g.dart';

@DriftAccessor(tables: [FoodEntries])
class FoodDao extends DatabaseAccessor<AppDatabase> with _$FoodDaoMixin {
  FoodDao(super.db);

  Future<List<FoodEntry>> getForDate(String date) =>
      (select(db.foodEntries)..where((t) => t.date.equals(date))).get();

  // Replace all entries for a date with the server response
  Future<void> replaceForDate(String date, List<FoodEntriesCompanion> rows) {
    return transaction(() async {
      await (delete(db.foodEntries)..where((t) => t.date.equals(date))).go();
      await db.foodEntries.insertAll(rows, mode: InsertMode.insertOrReplace);
    });
  }

  Future<void> insertOne(FoodEntriesCompanion row) =>
      db.foodEntries.insertOne(row, mode: InsertMode.insertOrReplace);

  // Convert API Map → companion
  static FoodEntriesCompanion fromMap(Map<String, dynamic> e) {
    return FoodEntriesCompanion(
      id: Value(e['id'] as String? ?? '${e['food_name']}_${e['date']}'),
      date: Value(e['date'] as String? ?? ''),
      foodName: Value(e['food_name'] as String? ?? ''),
      meal: Value(e['meal'] as String? ?? 'snack'),
      grams: Value((e['grams'] as num? ?? 0).toDouble()),
      calories: Value((e['calories'] as num? ?? 0).toInt()),
      proteinG: Value((e['protein_g'] as num?)?.toDouble()),
      carbsG: Value((e['carbs_g'] as num?)?.toDouble()),
      fatG: Value((e['fat_g'] as num?)?.toDouble()),
    );
  }

  // Convert DB row → Map (same shape as API response)
  static Map<String, dynamic> toMap(FoodEntry e) => {
    'id': e.id,
    'date': e.date,
    'food_name': e.foodName,
    'meal': e.meal,
    'grams': e.grams,
    'calories': e.calories,
    'protein_g': e.proteinG,
    'carbs_g': e.carbsG,
    'fat_g': e.fatG,
  };
}

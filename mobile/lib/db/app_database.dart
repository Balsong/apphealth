import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'daos/food_dao.dart';
import 'daos/workouts_dao.dart';
import 'daos/user_dao.dart';

part 'app_database.g.dart';

class FoodEntries extends Table {
  TextColumn get id => text()();
  TextColumn get date => text()();          // yyyy-MM-dd
  TextColumn get foodName => text()();
  TextColumn get meal => text()();
  RealColumn get grams => real()();
  IntColumn get calories => integer()();
  RealColumn get proteinG => real().nullable()();
  RealColumn get carbsG => real().nullable()();
  RealColumn get fatG => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class WorkoutEntries extends Table {
  TextColumn get id => text()();
  TextColumn get date => text()();          // yyyy-MM-dd
  TextColumn get exerciseName => text()();
  IntColumn get totalReps => integer().withDefault(const Constant(0))();
  IntColumn get totalSets => integer().withDefault(const Constant(1))();
  IntColumn get durationSec => integer().withDefault(const Constant(0))();
  RealColumn get caloriesBurned => real().withDefault(const Constant(0.0))();
  RealColumn get formScore => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class UserProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jsonData => text()();       // full /me response as JSON string
  DateTimeColumn get updatedAt => dateTime()();
}

@DriftDatabase(
  tables: [FoodEntries, WorkoutEntries, UserProfiles],
  daos: [FoodDao, WorkoutsDao, UserDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'forma.db'));
    return NativeDatabase.createInBackground(file);
  });
}

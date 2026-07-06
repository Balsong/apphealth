// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workouts_dao.dart';

// ignore_for_file: type=lint
mixin _$WorkoutsDaoMixin on DatabaseAccessor<AppDatabase> {
  $WorkoutEntriesTable get workoutEntries => attachedDatabase.workoutEntries;
  WorkoutsDaoManager get managers => WorkoutsDaoManager(this);
}

class WorkoutsDaoManager {
  final _$WorkoutsDaoMixin _db;
  WorkoutsDaoManager(this._db);
  $$WorkoutEntriesTableTableManager get workoutEntries =>
      $$WorkoutEntriesTableTableManager(
          _db.attachedDatabase, _db.workoutEntries);
}

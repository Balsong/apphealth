import 'dart:convert';
import 'package:drift/drift.dart';
import '../app_database.dart';

part 'user_dao.g.dart';

@DriftAccessor(tables: [UserProfiles])
class UserDao extends DatabaseAccessor<AppDatabase> with _$UserDaoMixin {
  UserDao(super.db);

  Future<Map<String, dynamic>?> get() async {
    final row = await (select(db.userProfiles)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
    if (row == null) return null;
    return json.decode(row.jsonData) as Map<String, dynamic>;
  }

  Future<void> save(Map<String, dynamic> data) async {
    await into(db.userProfiles).insertOnConflictUpdate(
      UserProfilesCompanion(
        id: const Value(1),
        jsonData: Value(json.encode(data)),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}

library user_profile_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'user_profile_dao.g.dart';

@DriftAccessor(tables: [UserProfilesTable])
class UserProfileDao extends DatabaseAccessor<PfaDatabase>
    with _$UserProfileDaoMixin {
  UserProfileDao(super.db);

  Future<UserProfileRow?> get() =>
      (select(userProfilesTable)..limit(1)).getSingleOrNull();

  Future<void> upsert(UserProfilesTableCompanion companion) =>
      into(userProfilesTable).insertOnConflictUpdate(companion);
}

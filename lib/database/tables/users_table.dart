// lib/database/tables/users_table.dart
import 'package:drift/drift.dart';

@DataClassName('AppUser')
class UsersTable extends Table {
  @override
  String get tableName => 'users';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get username => text().unique()();
  TextColumn get password => text()();
  /// 'admin' can manage users & settings; 'user' can only create bookings
  TextColumn get role => text().withDefault(const Constant('user'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}

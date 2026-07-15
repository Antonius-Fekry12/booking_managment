// lib/database/tables/event_types_table.dart
import 'package:drift/drift.dart';

@DataClassName('EventType')
class EventTypesTable extends Table {
  @override
  String get tableName => 'event_types';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(max: 100)();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

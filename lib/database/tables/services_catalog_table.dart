// lib/database/tables/services_catalog_table.dart
import 'package:drift/drift.dart';

@DataClassName('ServiceCatalog')
class ServicesCatalogTable extends Table {
  @override
  String get tableName => 'services_catalog';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(max: 150)();
  RealColumn get price => real().withDefault(const Constant(0.0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

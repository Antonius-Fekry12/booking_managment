// lib/database/tables/notifications_table.dart
import 'package:drift/drift.dart';
import 'bookings_table.dart';

@DataClassName('Notification')
class NotificationsTable extends Table {
  @override
  String get tableName => 'notifications';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(max: 150)();
  TextColumn get message => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  TextColumn get type => text()(); // e.g. new_booking, payment_added, booking_cancelled, reminder
  IntColumn get bookingId => integer().nullable().references(BookingsTable, #id)();
  // Tracks whether a native Windows toast has been sent for this notification
  BoolColumn get winToastSent => boolean().withDefault(const Constant(false))();
}
